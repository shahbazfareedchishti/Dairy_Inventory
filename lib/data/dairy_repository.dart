import '../models/domain_models.dart';

abstract class DairyRepository {
  Future<List<CattleGroup>> getCattleGroups();
  Future<List<FeedInventoryItem>> getFeedItems();
  Future<List<ClientProfile>> getClients();
  Future<List<FeedLog>> getFeedLogs();
  Future<List<MilkDeliveryLog>> getMilkLogs();

  Future<void> addCattleGroup(CattleGroup item);
  Future<void> addFeedItem(FeedInventoryItem item);
  Future<void> updateFeedItem(FeedInventoryItem item);
  Future<void> addClient(ClientProfile item);
  Future<void> addFeedLog(FeedLog item);
  Future<void> addMilkLog(MilkDeliveryLog item);
}
