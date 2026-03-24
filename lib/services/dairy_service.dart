import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../data/dairy_repository.dart';
import '../models/domain_models.dart';

class DairyService extends ChangeNotifier {
  DairyService({required DairyRepository repository})
    : _repository = repository;

  final DairyRepository _repository;

  final List<CattleGroup> _cattleGroups = <CattleGroup>[];
  final List<FeedInventoryItem> _feedItems = <FeedInventoryItem>[];
  final List<ClientProfile> _clients = <ClientProfile>[];
  final List<FeedLog> _feedLogs = <FeedLog>[];
  final List<MilkDeliveryLog> _milkLogs = <MilkDeliveryLog>[];

  bool _loading = true;
  int _idCounter = 0;

  bool get isLoading => _loading;

  UnmodifiableListView<CattleGroup> get cattleGroups =>
      UnmodifiableListView<CattleGroup>(_cattleGroups);

  UnmodifiableListView<FeedInventoryItem> get feedItems =>
      UnmodifiableListView<FeedInventoryItem>(_feedItems);

  UnmodifiableListView<ClientProfile> get clients =>
      UnmodifiableListView<ClientProfile>(_clients);

  UnmodifiableListView<FeedLog> get feedLogs =>
      UnmodifiableListView<FeedLog>(_feedLogs);

  UnmodifiableListView<MilkDeliveryLog> get milkLogs =>
      UnmodifiableListView<MilkDeliveryLog>(_milkLogs);

  int get totalCattleCount =>
      _cattleGroups.fold<int>(0, (sum, entry) => sum + entry.count);

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();

    _cattleGroups
      ..clear()
      ..addAll(await _repository.getCattleGroups());

    _feedItems
      ..clear()
      ..addAll(await _repository.getFeedItems());

    _clients
      ..clear()
      ..addAll(await _repository.getClients());

    _feedLogs
      ..clear()
      ..addAll(await _repository.getFeedLogs());

    _milkLogs
      ..clear()
      ..addAll(await _repository.getMilkLogs());

    _sortData();

    _loading = false;
    notifyListeners();
  }

  Future<void> addCattleGroup({
    required String name,
    required String breed,
    required int count,
    String? notes,
  }) async {
    final trimmedName = name.trim();
    final trimmedBreed = breed.trim();
    final trimmedNotes = notes?.trim();

    if (trimmedName.isEmpty) {
      throw StateError('Cattle group name is required.');
    }

    if (trimmedBreed.isEmpty) {
      throw StateError('Breed is required.');
    }

    if (count <= 0) {
      throw StateError('Cattle count must be greater than zero.');
    }

    final entry = CattleGroup(
      id: _nextId('cattle'),
      name: trimmedName,
      breed: trimmedBreed,
      count: count,
      createdAt: DateTime.now(),
      notes: trimmedNotes?.isEmpty == true ? null : trimmedNotes,
    );

    await _repository.addCattleGroup(entry);
    _cattleGroups.add(entry);
    _sortData();
    notifyListeners();
  }

  Future<void> addFeedItem({
    required String name,
    required double openingStockKg,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw StateError('Feed name is required.');
    }

    if (openingStockKg < 0) {
      throw StateError('Opening stock cannot be negative.');
    }

    final entry = FeedInventoryItem(
      id: _nextId('feed'),
      name: trimmedName,
      stockKg: openingStockKg,
      createdAt: DateTime.now(),
    );

    await _repository.addFeedItem(entry);
    _feedItems.add(entry);
    _sortData();
    notifyListeners();
  }

  Future<void> restockFeed({
    required String feedItemId,
    required double quantityKg,
  }) async {
    if (quantityKg <= 0) {
      throw StateError('Restock quantity must be greater than zero.');
    }

    final index = _feedItems.indexWhere((item) => item.id == feedItemId);
    if (index == -1) {
      throw StateError('Feed item not found.');
    }

    final current = _feedItems[index];
    final updated = current.copyWith(stockKg: current.stockKg + quantityKg);

    await _repository.updateFeedItem(updated);
    _feedItems[index] = updated;
    _sortData();
    notifyListeners();
  }

  Future<void> addClient({
    required String name,
    required ClientCycleType cycleType,
    String? phone,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhone = phone?.trim();

    if (trimmedName.isEmpty) {
      throw StateError('Client name is required.');
    }

    final entry = ClientProfile(
      id: _nextId('client'),
      name: trimmedName,
      cycleType: cycleType,
      createdAt: DateTime.now(),
      phone: trimmedPhone?.isEmpty == true ? null : trimmedPhone,
    );

    await _repository.addClient(entry);
    _clients.add(entry);
    _sortData();
    notifyListeners();
  }

  Future<void> addFeedLog({
    required String feedItemId,
    required double quantityKg,
    required DateTime date,
    required String servantName,
    String? notes,
  }) async {
    if (quantityKg <= 0) {
      throw StateError('Feed quantity must be greater than zero.');
    }

    final trimmedServant = servantName.trim();
    if (trimmedServant.isEmpty) {
      throw StateError('Servant name is required.');
    }

    final index = _feedItems.indexWhere((item) => item.id == feedItemId);
    if (index == -1) {
      throw StateError('Feed item not found.');
    }

    final feedItem = _feedItems[index];
    if (feedItem.stockKg < quantityKg) {
      throw StateError(
        'Insufficient stock. ${feedItem.name} has only ${feedItem.stockKg.toStringAsFixed(2)} kg left.',
      );
    }

    final updatedFeed = feedItem.copyWith(
      stockKg: feedItem.stockKg - quantityKg,
    );

    final log = FeedLog(
      id: _nextId('feed-log'),
      feedItemId: feedItem.id,
      quantityKg: quantityKg,
      date: date,
      servantName: trimmedServant,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
    );

    await _repository.updateFeedItem(updatedFeed);
    await _repository.addFeedLog(log);

    _feedItems[index] = updatedFeed;
    _feedLogs.add(log);
    _sortData();
    notifyListeners();
  }

  Future<void> addMilkDelivery({
    required String clientId,
    required double quantityLiters,
    required DateTime date,
    required String servantName,
    String? notes,
  }) async {
    if (quantityLiters <= 0) {
      throw StateError('Milk quantity must be greater than zero.');
    }

    final trimmedServant = servantName.trim();
    if (trimmedServant.isEmpty) {
      throw StateError('Servant name is required.');
    }

    final client = _clients.where((item) => item.id == clientId).firstOrNull;
    if (client == null) {
      throw StateError('Client not found.');
    }

    final log = MilkDeliveryLog(
      id: _nextId('milk-log'),
      clientId: client.id,
      quantityLiters: quantityLiters,
      date: date,
      servantName: trimmedServant,
      cycleId: resolveCycleId(client: client, date: date),
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
    );

    await _repository.addMilkLog(log);
    _milkLogs.add(log);
    _sortData();
    notifyListeners();
  }

  double totalFeedKg(ReportRange range) {
    return _feedLogs
        .where((entry) => range.contains(entry.date))
        .fold<double>(0, (sum, entry) => sum + entry.quantityKg);
  }

  double totalMilkLiters(ReportRange range) {
    return _milkLogs
        .where((entry) => range.contains(entry.date))
        .fold<double>(0, (sum, entry) => sum + entry.quantityLiters);
  }

  double litersPerKg(ReportRange range) {
    final totalFeed = totalFeedKg(range);
    if (totalFeed == 0) {
      return 0;
    }
    return totalMilkLiters(range) / totalFeed;
  }

  Map<ClientProfile, double> milkByClient(ReportRange range) {
    final totals = <String, double>{};

    for (final log in _milkLogs.where((entry) => range.contains(entry.date))) {
      totals[log.clientId] = (totals[log.clientId] ?? 0) + log.quantityLiters;
    }

    final output = <ClientProfile, double>{};
    for (final client in _clients) {
      final quantity = totals[client.id];
      if (quantity != null && quantity > 0) {
        output[client] = quantity;
      }
    }

    return output;
  }

  Map<FeedInventoryItem, double> feedByType(ReportRange range) {
    final totals = <String, double>{};

    for (final log in _feedLogs.where((entry) => range.contains(entry.date))) {
      totals[log.feedItemId] = (totals[log.feedItemId] ?? 0) + log.quantityKg;
    }

    final output = <FeedInventoryItem, double>{};
    for (final item in _feedItems) {
      final quantity = totals[item.id];
      if (quantity != null && quantity > 0) {
        output[item] = quantity;
      }
    }

    return output;
  }

  List<CycleSummary> cycleSummaries(ReportRange range) {
    final grouped = <String, double>{};

    for (final log in _milkLogs.where((entry) => range.contains(entry.date))) {
      final key = '${log.clientId}|${log.cycleId}';
      grouped[key] = (grouped[key] ?? 0) + log.quantityLiters;
    }

    final results = <CycleSummary>[];

    grouped.forEach((key, totalLiters) {
      final split = key.split('|');
      if (split.length != 2) {
        return;
      }

      final clientId = split[0];
      final cycleId = split[1];
      final client = _clients
          .where((entry) => entry.id == clientId)
          .firstOrNull;

      if (client == null) {
        return;
      }

      results.add(
        CycleSummary(
          cycleId: cycleId,
          clientId: client.id,
          clientName: client.name,
          totalLiters: totalLiters,
          cycleType: client.cycleType,
        ),
      );
    });

    results.sort((a, b) => b.totalLiters.compareTo(a.totalLiters));
    return results;
  }

  List<FeedLog> recentFeedLogs({int count = 5}) {
    final copy = List<FeedLog>.of(_feedLogs)
      ..sort((a, b) => b.date.compareTo(a.date));
    return copy.take(count).toList();
  }

  List<MilkDeliveryLog> recentMilkLogs({int count = 5}) {
    final copy = List<MilkDeliveryLog>.of(_milkLogs)
      ..sort((a, b) => b.date.compareTo(a.date));
    return copy.take(count).toList();
  }

  FeedInventoryItem? findFeedItem(String id) {
    return _feedItems.where((entry) => entry.id == id).firstOrNull;
  }

  ClientProfile? findClient(String id) {
    return _clients.where((entry) => entry.id == id).firstOrNull;
  }

  String resolveCycleId({
    required ClientProfile client,
    required DateTime date,
  }) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    switch (client.cycleType) {
      case ClientCycleType.daily:
        return '${client.id}-$year$month$day';
      case ClientCycleType.weekly:
        final week = _isoWeekNumber(date).toString().padLeft(2, '0');
        return '${client.id}-$year-W$week';
      case ClientCycleType.monthly:
        return '${client.id}-$year-$month';
    }
  }

  int _isoWeekNumber(DateTime date) {
    final weekday = date.weekday;
    final thursday = date.add(Duration(days: 4 - weekday));
    final firstDay = DateTime(thursday.year, 1, 1);
    return ((thursday.difference(firstDay).inDays) / 7).floor() + 1;
  }

  String _nextId(String prefix) {
    _idCounter += 1;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }

  void _sortData() {
    _cattleGroups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _feedItems.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    _clients.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    _feedLogs.sort((a, b) => b.date.compareTo(a.date));
    _milkLogs.sort((a, b) => b.date.compareTo(a.date));
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull {
    if (isEmpty) {
      return null;
    }
    return first;
  }
}
