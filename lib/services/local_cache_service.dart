import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/market_location_model.dart';
import '../models/order_model.dart';

/// Offline-first local cache using SharedPreferences.
/// Keeps vendor packing checklists and customer pickup stubs accessible
/// during intermittent mobile connectivity inside wet markets.
class LocalCacheService {
  static const String _ordersKey = 'palengkego_cached_orders_v1';
  static const String _lastPickupStubKey = 'palengkego_last_pickup_stub_v1';
  static const String _knownOrderStatusesPrefix =
      'palengkego_known_order_statuses_v1_';
  static const String _psgcCachePrefix = 'palengkego_psgc_v1_';

  Future<void> cacheOrders(List<OrderModel> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(orders.map((o) => o.toJson()).toList());
    await prefs.setString(_ordersKey, encoded);
  }

  Future<List<OrderModel>> loadCachedOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ordersKey);
    if (raw == null || raw.isEmpty) return const [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveLastPickupStub(OrderModel order) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastPickupStubKey, jsonEncode(order.toJson()));
  }

  Future<OrderModel?> loadLastPickupStub() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastPickupStubKey);
    if (raw == null || raw.isEmpty) return null;
    return OrderModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveKnownOrderStatuses(
    String userId,
    Map<String, String> statuses,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_knownOrderStatusesPrefix$userId',
      jsonEncode(statuses),
    );
  }

  Future<Map<String, String>> loadKnownOrderStatuses(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_knownOrderStatusesPrefix$userId');
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, value.toString()));
  }

  Future<void> clearUserSessionCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_ordersKey);
    await prefs.remove(_lastPickupStubKey);
  }

  Future<void> savePsgcLocations(
    String key,
    List<MarketLocationModel> locations,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_psgcCachePrefix$key',
      jsonEncode(locations.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<MarketLocationModel>> loadPsgcLocations(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_psgcCachePrefix$key');
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => MarketLocationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
