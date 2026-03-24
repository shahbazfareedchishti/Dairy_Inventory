import 'package:flutter/foundation.dart';

enum ClientCycleType { daily, weekly, monthly }

extension ClientCycleTypeLabel on ClientCycleType {
  String get label {
    switch (this) {
      case ClientCycleType.daily:
        return 'Daily';
      case ClientCycleType.weekly:
        return 'Weekly';
      case ClientCycleType.monthly:
        return 'Monthly';
    }
  }
}

@immutable
class CattleGroup {
  const CattleGroup({
    required this.id,
    required this.name,
    required this.breed,
    required this.count,
    required this.createdAt,
    this.notes,
  });

  final String id;
  final String name;
  final String breed;
  final int count;
  final DateTime createdAt;
  final String? notes;
}

@immutable
class FeedInventoryItem {
  const FeedInventoryItem({
    required this.id,
    required this.name,
    required this.stockKg,
    required this.createdAt,
  });

  final String id;
  final String name;
  final double stockKg;
  final DateTime createdAt;

  FeedInventoryItem copyWith({double? stockKg}) {
    return FeedInventoryItem(
      id: id,
      name: name,
      stockKg: stockKg ?? this.stockKg,
      createdAt: createdAt,
    );
  }
}

@immutable
class ClientProfile {
  const ClientProfile({
    required this.id,
    required this.name,
    required this.cycleType,
    required this.createdAt,
    this.phone,
  });

  final String id;
  final String name;
  final ClientCycleType cycleType;
  final DateTime createdAt;
  final String? phone;
}

@immutable
class FeedLog {
  const FeedLog({
    required this.id,
    required this.feedItemId,
    required this.quantityKg,
    required this.date,
    required this.servantName,
    this.notes,
  });

  final String id;
  final String feedItemId;
  final double quantityKg;
  final DateTime date;
  final String servantName;
  final String? notes;
}

@immutable
class MilkDeliveryLog {
  const MilkDeliveryLog({
    required this.id,
    required this.clientId,
    required this.quantityLiters,
    required this.date,
    required this.servantName,
    required this.cycleId,
    this.notes,
  });

  final String id;
  final String clientId;
  final double quantityLiters;
  final DateTime date;
  final String servantName;
  final String cycleId;
  final String? notes;
}

@immutable
class CycleSummary {
  const CycleSummary({
    required this.cycleId,
    required this.clientId,
    required this.clientName,
    required this.totalLiters,
    required this.cycleType,
  });

  final String cycleId;
  final String clientId;
  final String clientName;
  final double totalLiters;
  final ClientCycleType cycleType;
}

enum ReportPreset { today, last7Days, thisMonth, all }

extension ReportPresetLabel on ReportPreset {
  String get label {
    switch (this) {
      case ReportPreset.today:
        return 'Today';
      case ReportPreset.last7Days:
        return 'Last 7 Days';
      case ReportPreset.thisMonth:
        return 'This Month';
      case ReportPreset.all:
        return 'All Time';
    }
  }
}

@immutable
class ReportRange {
  const ReportRange({
    required this.start,
    required this.end,
    required this.preset,
  });

  final DateTime start;
  final DateTime end;
  final ReportPreset preset;

  bool contains(DateTime value) {
    return !value.isBefore(start) && !value.isAfter(end);
  }

  static ReportRange fromPreset(ReportPreset preset, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final dayStart = DateTime(reference.year, reference.month, reference.day);

    switch (preset) {
      case ReportPreset.today:
        return ReportRange(
          start: dayStart,
          end: dayStart
              .add(const Duration(days: 1))
              .subtract(const Duration(milliseconds: 1)),
          preset: preset,
        );
      case ReportPreset.last7Days:
        return ReportRange(
          start: dayStart.subtract(const Duration(days: 6)),
          end: dayStart
              .add(const Duration(days: 1))
              .subtract(const Duration(milliseconds: 1)),
          preset: preset,
        );
      case ReportPreset.thisMonth:
        final monthStart = DateTime(reference.year, reference.month);
        final nextMonth = reference.month == 12
            ? DateTime(reference.year + 1, 1)
            : DateTime(reference.year, reference.month + 1);
        return ReportRange(
          start: monthStart,
          end: nextMonth.subtract(const Duration(milliseconds: 1)),
          preset: preset,
        );
      case ReportPreset.all:
        return ReportRange(
          start: DateTime(2000),
          end: DateTime(2100),
          preset: preset,
        );
    }
  }
}
