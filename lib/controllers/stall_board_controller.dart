import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/market_location_model.dart';
import '../models/product_model.dart';
import '../models/stall_model.dart';
import '../services/local_cache_service.dart';
import '../services/market_repository.dart';
import '../services/psgc_api_service.dart';

/// MVC Controller for the Daily Stall & Price Board and PSGC market filtering.
class StallBoardController extends ChangeNotifier {
  StallBoardController({
    required this._repository,
    required this._psgcApiService,
    LocalCacheService? cacheService,
  }) : _cacheService = cacheService ?? LocalCacheService();

  static const String _defaultRegionCode = '1100000000';

  final MarketRepository _repository;
  final PsgcApiService _psgcApiService;
  final LocalCacheService _cacheService;

  List<StallModel> _allStalls = [];
  List<ProductModel> _activeStallProducts = [];
  List<MarketLocationModel> _cities = [];
  List<MarketLocationModel> _barangays = [];

  MarketSection? _selectedSection;
  MarketLocationModel? _selectedCity;
  MarketLocationModel? _selectedBarangay;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isLoadingLocations = false;
  String? _locationError;

  bool get isLoading => _isLoading;
  bool get isLoadingLocations => _isLoadingLocations;
  String? get locationError => _locationError;
  MarketSection? get selectedSection => _selectedSection;
  MarketLocationModel? get selectedCity => _selectedCity;
  MarketLocationModel? get selectedBarangay => _selectedBarangay;
  String get searchQuery => _searchQuery;
  bool get hasActiveFilters =>
      _selectedSection != null ||
      _selectedCity != null ||
      _selectedBarangay != null ||
      _searchQuery.trim().isNotEmpty;
  List<MarketLocationModel> get cities => _cities;
  List<MarketLocationModel> get barangays => _barangays;
  List<ProductModel> get activeStallProducts => _activeStallProducts;

  List<StallModel> get filteredStalls {
    return _allStalls.where((stall) {
      final matchesSection =
          _selectedSection == null || stall.section == _selectedSection;
      final matchesCity =
          _selectedCity == null || stall.city == _selectedCity!.name;
      final matchesBarangay =
          _selectedBarangay == null || stall.barangay == _selectedBarangay!.name;
      final query = _searchQuery.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          stall.name.toLowerCase().contains(query) ||
          stall.marketName.toLowerCase().contains(query) ||
          stall.section.label.toLowerCase().contains(query);
      return matchesSection && matchesCity && matchesBarangay && matchesSearch;
    }).toList();
  }

  Future<void> initializeBoard() async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.wait([
        _repository.getStalls().then((stalls) => _allStalls = stalls),
        _loadCities(),
      ]);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Reloads stalls (and cities if not yet loaded) for pull-to-refresh.
  Future<void> refreshBoard() async {
    _allStalls = await _repository.getStalls();
    if (_cities.isEmpty) {
      await _loadCities();
    }
    notifyListeners();
  }

  Future<void> _loadCities() async {
    _cities = await _loadLocationsWithCache(
      cacheKey: 'cities_$_defaultRegionCode',
      fetch: () => _psgcApiService.fetchCities(regionCode: _defaultRegionCode),
    );
  }

  Future<void> retryLocationLoad() async {
    if (_isLoadingLocations) return;
    _isLoadingLocations = true;
    notifyListeners();
    try {
      final selectedCity = _selectedCity;
      if (selectedCity == null) {
        await _loadCities();
      } else {
        await _loadBarangays(selectedCity);
      }
    } finally {
      _isLoadingLocations = false;
      notifyListeners();
    }
  }

  Future<void> _loadBarangays(MarketLocationModel city) async {
    _barangays = await _loadLocationsWithCache(
      cacheKey: 'barangays_${city.code}',
      fetch: () => _psgcApiService.fetchBarangays(city.code),
    );
  }

  Future<List<MarketLocationModel>> _loadLocationsWithCache({
    required String cacheKey,
    required Future<List<MarketLocationModel>> Function() fetch,
  }) async {
    try {
      final locations = await fetch();
      _locationError = null;
      if (locations.isNotEmpty) {
        unawaited(_cacheService.savePsgcLocations(cacheKey, locations));
      }
      return locations;
    } on StateError catch (error) {
      return _fallbackFromCache(cacheKey, error.message.toString());
    } on FormatException catch (error) {
      return _fallbackFromCache(cacheKey, error.message.toString());
    }
  }

  Future<List<MarketLocationModel>> _fallbackFromCache(
    String cacheKey,
    String errorMessage,
  ) async {
    final cached = await _cacheService.loadPsgcLocations(cacheKey);
    if (cached.isNotEmpty) {
      _locationError = null;
      return cached;
    }
    _locationError = errorMessage;
    return [];
  }

  Future<void> refreshStalls() async {
    _allStalls = await _repository.getStalls();
    notifyListeners();
  }

  void selectSection(MarketSection? section) {
    _selectedSection = section;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> selectCity(MarketLocationModel? city) async {
    _selectedCity = city;
    _selectedBarangay = null;
    _barangays = [];
    _locationError = null;
    if (city == null) {
      notifyListeners();
      return;
    }
    _isLoadingLocations = true;
    notifyListeners();
    try {
      await _loadBarangays(city);
    } finally {
      _isLoadingLocations = false;
    }
    notifyListeners();
  }

  void selectBarangay(MarketLocationModel? barangay) {
    _selectedBarangay = barangay;
    notifyListeners();
  }

  void clearFilters() {
    _selectedSection = null;
    _selectedCity = null;
    _selectedBarangay = null;
    _barangays = [];
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> loadProductsForStall(String stallId) async {
    _activeStallProducts = [];
    notifyListeners();
    _activeStallProducts = await _repository.getProductsForStall(stallId);
    notifyListeners();
  }
}
