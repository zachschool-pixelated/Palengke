import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../models/market_location_model.dart';

/// REST client for the Philippine Standard Geographic Code (PSGC) API.
/// Categorizes wet markets by region, city/municipality, and barangay.
class PsgcApiService {
  PsgcApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<MarketLocationModel>> fetchRegions() => _fetch('regions');

  Future<List<MarketLocationModel>> fetchProvinces(String regionCode) =>
      _fetch('regions/$regionCode/provinces');

  Future<List<MarketLocationModel>> fetchCities({
    String? regionCode,
    String? provinceCode,
  }) {
    if (provinceCode != null) {
      return _fetch('provinces/$provinceCode/cities-municipalities');
    }
    return regionCode == null
        ? _fetch('cities-municipalities')
        : _fetch('regions/$regionCode/cities-municipalities');
  }

  Future<List<MarketLocationModel>> fetchBarangays(String cityCode) =>
      _fetch('cities-municipalities/$cityCode/barangays');

  Future<List<MarketLocationModel>> _fetch(String path) async {
    final http.Response response;
    try {
      response = await _client
          .get(Uri.parse('${AppConstants.psgcBaseUrl}/$path'))
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw StateError('PSGC Cloud timed out. Check your connection and retry.');
    } on http.ClientException catch (error) {
      throw StateError('Could not reach PSGC Cloud: ${error.message}');
    }

    if (response.statusCode != 200) {
      throw StateError('PSGC Cloud returned HTTP ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['data'] is! List) {
      throw const FormatException('PSGC Cloud returned an unexpected response.');
    }
    final data = decoded['data'] as List;
    final locations = data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException(
              'PSGC Cloud returned an invalid location.',
            );
          }
          return MarketLocationModel.fromJson(item);
        })
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return locations;
  }
}
