import '../models/domain_models.dart';
import 'dairy_repository.dart';

class InMemoryDairyRepository implements DairyRepository {
  InMemoryDairyRepository({bool seedDemoData = false}) {
    if (seedDemoData) {
      _seed();
    }
  }

  final List<CattleGroup> _cattle = <CattleGroup>[];
  final List<FeedInventoryItem> _feedItems = <FeedInventoryItem>[];
  final List<ClientProfile> _clients = <ClientProfile>[];
  final List<FeedLog> _feedLogs = <FeedLog>[];
  final List<MilkDeliveryLog> _milkLogs = <MilkDeliveryLog>[];

  @override
  Future<List<CattleGroup>> getCattleGroups() async =>
      List<CattleGroup>.unmodifiable(_cattle);

  @override
  Future<List<FeedInventoryItem>> getFeedItems() async =>
      List<FeedInventoryItem>.unmodifiable(_feedItems);

  @override
  Future<List<ClientProfile>> getClients() async =>
      List<ClientProfile>.unmodifiable(_clients);

  @override
  Future<List<FeedLog>> getFeedLogs() async =>
      List<FeedLog>.unmodifiable(_feedLogs);

  @override
  Future<List<MilkDeliveryLog>> getMilkLogs() async =>
      List<MilkDeliveryLog>.unmodifiable(_milkLogs);

  @override
  Future<void> addCattleGroup(CattleGroup item) async {
    _cattle.add(item);
  }

  @override
  Future<void> addFeedItem(FeedInventoryItem item) async {
    _feedItems.add(item);
  }

  @override
  Future<void> updateFeedItem(FeedInventoryItem item) async {
    final index = _feedItems.indexWhere((element) => element.id == item.id);
    if (index != -1) {
      _feedItems[index] = item;
    }
  }

  @override
  Future<void> addClient(ClientProfile item) async {
    _clients.add(item);
  }

  @override
  Future<void> addFeedLog(FeedLog item) async {
    _feedLogs.add(item);
  }

  @override
  Future<void> addMilkLog(MilkDeliveryLog item) async {
    _milkLogs.add(item);
  }

  void _seed() {
    final now = DateTime.now();

    _cattle.add(
      CattleGroup(
        id: 'cattle-demo-1',
        name: 'Buffalo Group A',
        breed: 'Nili Ravi',
        count: 8,
        createdAt: now,
      ),
    );

    _feedItems.add(
      FeedInventoryItem(
        id: 'feed-demo-1',
        name: 'Green Fodder',
        stockKg: 120,
        createdAt: now,
      ),
    );

    _clients.add(
      ClientProfile(
        id: 'client-demo-1',
        name: 'Client 1',
        cycleType: ClientCycleType.weekly,
        createdAt: now,
      ),
    );
  }
}
