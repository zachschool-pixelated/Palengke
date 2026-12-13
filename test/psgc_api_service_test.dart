import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkego/services/psgc_api_service.dart';

void main() {
  test('loads and parses the PSGC Cloud v2 address hierarchy', () async {
    final requestedPaths = <String>[];
    final client = MockClient((request) async {
      requestedPaths.add(request.url.path);
      final data = switch (request.url.path) {
        '/api/v2/regions' => [
          {'code': '1100000000', 'name': 'Region XI (Davao Region)'},
          {'code': '0100000000', 'name': 'Region I (Ilocos Region)'},
        ],
        '/api/v2/regions/1100000000/provinces' => [
          {'code': '1102400000', 'name': 'Davao del Sur'},
        ],
        '/api/v2/provinces/1102400000/cities-municipalities' => [
          {'code': '1130700000', 'name': 'City of Davao '},
        ],
        '/api/v2/regions/1300000000/cities-municipalities' => [
          {'code': '1374040000', 'name': 'City of Manila'},
        ],
        '/api/v2/cities-municipalities/1130700000/barangays' => [
          {'code': '1130700002', 'name': 'Agdao'},
        ],
        _ => throw StateError('Unexpected PSGC path: ${request.url.path}'),
      };
      return http.Response(jsonEncode({'data': data}), 200);
    });
    final service = PsgcApiService(client: client);

    final regions = await service.fetchRegions();
    final provinces = await service.fetchProvinces('1100000000');
    final cities = await service.fetchCities(provinceCode: '1102400000');
    final ncrCities = await service.fetchCities(regionCode: '1300000000');
    final barangays = await service.fetchBarangays('1130700000');

    expect(regions.map((location) => location.name), [
      'Region I (Ilocos Region)',
      'Region XI (Davao Region)',
    ]);
    expect(provinces.single.code, '1102400000');
    expect(cities.single.name, 'City of Davao');
    expect(ncrCities.single.name, 'City of Manila');
    expect(barangays.single.name, 'Agdao');
    expect(requestedPaths, [
      '/api/v2/regions',
      '/api/v2/regions/1100000000/provinces',
      '/api/v2/provinces/1102400000/cities-municipalities',
      '/api/v2/regions/1300000000/cities-municipalities',
      '/api/v2/cities-municipalities/1130700000/barangays',
    ]);
  });

  test('reports API failures instead of substituting fallback locations', () {
    final service = PsgcApiService(
      client: MockClient((_) async => http.Response('Unavailable', 503)),
    );

    expect(service.fetchRegions(), throwsA(isA<StateError>()));
  });
}
