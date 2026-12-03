import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../models/market_location_model.dart';

/// REST client for the Philippine Standard Geographic Code (PSGC) API.
/// Categorizes wet markets by region, city/municipality, and barangay.
class PsgcApiService {
  PsgcApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<MarketLocationModel>> fetchCities({String? regionCode}) async {
    final endpoint = regionCode == null
        ? '${AppConstants.psgcBaseUrl}/cities-municipalities/'
        : '${AppConstants.psgcBaseUrl}/regions/$regionCode/cities-municipalities/';

    try {
      final response = await _client
          .get(Uri.parse(endpoint))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        final locations = data
            .map((e) => MarketLocationModel.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        return locations;
      }
    } catch (_) {
      // Fallback below keeps the UI functional offline or in restricted networks.
    }

    return const [
      MarketLocationModel(code: '112402000', name: 'City of Davao'),
      MarketLocationModel(code: '112403000', name: 'City of Digos'),
      MarketLocationModel(code: '112319000', name: 'City of Tagum'),
    ];
  }

  Future<List<MarketLocationModel>> fetchBarangays(String cityCode) async {
    final endpoint =
        '${AppConstants.psgcBaseUrl}/cities-municipalities/$cityCode/barangays/';
    try {
      final response = await _client
          .get(Uri.parse(endpoint))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        final locations = data
            .map((e) => MarketLocationModel.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        return locations;
      }
    } catch (_) {
      // Fallback below for offline mode.
    }

    return const [
      MarketLocationModel(code: '112402001', name: 'Poblacion District (Bankerohan)'),
      MarketLocationModel(code: '112402002', name: 'Agdao Proper'),
      MarketLocationModel(code: '112402003', name: 'Toril Poblacion'),
    ];
  }
}
