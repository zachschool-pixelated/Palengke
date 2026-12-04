import 'package:flutter/foundation.dart';

import '../models/market_location_model.dart';
import '../models/product_model.dart';
import '../models/stall_model.dart';
import '../services/market_repository.dart';
import '../services/psgc_api_service.dart';

/// MVC Controller for the Daily Stall & Price Board and PSGC market filtering.
class StallBoardController extends ChangeNotifier {
  StallBoardController({
    required this._repository,
    required this._psgcApiService,
  });

  final MarketRepository _repository;
  final PsgcApiService _psgcApiService;

  List<StallModel> _allStalls = [];
  List<ProductModel> _activeStallProducts = [];
  List<MarketLocationModel> _cities = [];
  List<MarketLocationModel> _barangays = [];

  MarketSection? _selectedSection;
  MarketLocationModel? _selectedCity;
  MarketLocationModel? _selectedBarangay;
  String _searchQuery = '';
  bool _isLoading = false;

  bool get isLoading => _isLoading;
  MarketSection? get selectedSection => _selectedSection;
  MarketLocationModel? get selectedCity => _selectedCity;
  MarketLocationModel? get selectedBarangay => _selectedBarangay;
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
      _allStalls = await _repository.getStalls();
      _cities = await _psgcApiService.fetchCities(regionCode: '110000000');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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
    _barangays = city == null
        ? []
        : await _psgcApiService.fetchBarangays(city.code);
    notifyListeners();
  }

  void selectBarangay(MarketLocationModel? barangay) {
    _selectedBarangay = barangay;
    notifyListeners();
  }

  Future<void> loadProductsForStall(String stallId) async {
    _activeStallProducts = [];
    notifyListeners();
    _activeStallProducts = await _repository.getProductsForStall(stallId);
    notifyListeners();
  }
}
