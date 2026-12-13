import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/market_location_model.dart';
import '../../models/stall_model.dart';
import '../../models/vendor_application_model.dart';
import '../../services/firestore_admin_service.dart';
import '../../services/psgc_api_service.dart';

class VendorApplicationView extends StatefulWidget {
  const VendorApplicationView({super.key});

  @override
  State<VendorApplicationView> createState() => _VendorApplicationViewState();
}

class _VendorApplicationViewState extends State<VendorApplicationView> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _stallController = TextEditingController();
  final _marketController = TextEditingController();
  final _descriptionController = TextEditingController();

  List<MarketLocationModel> _regions = [];
  List<MarketLocationModel> _provinces = [];
  List<MarketLocationModel> _cities = [];
  List<MarketLocationModel> _barangays = [];
  MarketLocationModel? _selectedRegion;
  MarketLocationModel? _selectedProvince;
  MarketLocationModel? _selectedCity;
  MarketLocationModel? _selectedBarangay;
  MarketSection _section = MarketSection.vegetables;
  Future<VendorApplicationModel?>? _existingApplication;
  bool _isSubmitting = false;
  bool _isLoadingLocations = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _existingApplication = context
          .read<FirestoreAdminService>()
          .getApplication(user.uid);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadRegions());
      });
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _stallController.dispose();
    _marketController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadRegions() async {
    setState(() {
      _isLoadingLocations = true;
      _locationError = null;
    });
    try {
      final regions = await context.read<PsgcApiService>().fetchRegions();
      if (!mounted) return;
      setState(() {
        _regions = regions;
        _isLoadingLocations = false;
      });
    } on StateError catch (error) {
      if (mounted) _setLocationError(error.message);
    } on FormatException catch (error) {
      if (mounted) _setLocationError(error.message.toString());
    }
  }

  Future<void> _loadProvinces(MarketLocationModel region) async {
    setState(() {
      _isLoadingLocations = true;
      _locationError = null;
    });
    try {
      final service = context.read<PsgcApiService>();
      final provinces = await service.fetchProvinces(region.code);
      final cities = provinces.isEmpty
          ? await service.fetchCities(regionCode: region.code)
          : <MarketLocationModel>[];
      if (!mounted) return;
      setState(() {
        _provinces = provinces;
        _cities = cities;
        _isLoadingLocations = false;
      });
    } on StateError catch (error) {
      if (mounted) _setLocationError(error.message);
    } on FormatException catch (error) {
      if (mounted) _setLocationError(error.message.toString());
    }
  }

  Future<void> _loadCities({String? provinceCode, String? regionCode}) async {
    setState(() {
      _isLoadingLocations = true;
      _locationError = null;
    });
    try {
      final cities = await context.read<PsgcApiService>().fetchCities(
        regionCode: regionCode,
        provinceCode: provinceCode,
      );
      if (!mounted) return;
      setState(() {
        _cities = cities;
        _isLoadingLocations = false;
      });
    } on StateError catch (error) {
      if (mounted) _setLocationError(error.message);
    } on FormatException catch (error) {
      if (mounted) _setLocationError(error.message.toString());
    }
  }

  Future<void> _loadBarangays(MarketLocationModel city) async {
    setState(() {
      _isLoadingLocations = true;
      _locationError = null;
    });
    try {
      final barangays = await context
          .read<PsgcApiService>()
          .fetchBarangays(city.code);
      if (!mounted) return;
      setState(() {
        _barangays = barangays;
        _isLoadingLocations = false;
      });
    } on StateError catch (error) {
      if (mounted) _setLocationError(error.message);
    } on FormatException catch (error) {
      if (mounted) _setLocationError(error.message.toString());
    }
  }

  void _setLocationError(String message) {
    setState(() {
      _locationError = message;
      _isLoadingLocations = false;
    });
  }

  void _selectRegion(MarketLocationModel? region) {
    setState(() {
      _selectedRegion = region;
      _selectedProvince = null;
      _selectedCity = null;
      _selectedBarangay = null;
      _provinces = [];
      _cities = [];
      _barangays = [];
      _locationError = null;
    });
    if (region != null) unawaited(_loadProvinces(region));
  }

  void _selectProvince(MarketLocationModel? province) {
    setState(() {
      _selectedProvince = province;
      _selectedCity = null;
      _selectedBarangay = null;
      _cities = [];
      _barangays = [];
      _locationError = null;
    });
    if (province != null) {
      unawaited(_loadCities(provinceCode: province.code));
    }
  }

  void _selectCity(MarketLocationModel? city) {
    setState(() {
      _selectedCity = city;
      _selectedBarangay = null;
      _barangays = [];
      _locationError = null;
    });
    if (city != null) unawaited(_loadBarangays(city));
  }

  void _retryLocationLoad() {
    if (_selectedCity != null) {
      unawaited(_loadBarangays(_selectedCity!));
    } else if (_selectedProvince != null) {
      unawaited(_loadCities(provinceCode: _selectedProvince!.code));
    } else if (_selectedRegion != null) {
      unawaited(_loadProvinces(_selectedRegion!));
    } else {
      unawaited(_loadRegions());
    }
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage('Sign in before submitting a vendor application.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final adminService = context.read<FirestoreAdminService>();
      final application = VendorApplicationModel(
        id: user.uid,
        applicantId: user.uid,
        applicantName: user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : 'PalengkeGo applicant',
        email: user.email ?? '',
        phoneNumber: _phoneController.text.trim(),
        stallName: _stallController.text.trim(),
        section: _section,
        marketName: _marketController.text.trim(),
        city: _selectedCity!.name,
        barangay: _selectedBarangay!.name,
        region: _selectedRegion!.name,
        province: _selectedProvince?.name ?? '',
        regionCode: _selectedRegion!.code,
        provinceCode: _selectedProvince?.code ?? '',
        cityCode: _selectedCity!.code,
        barangayCode: _selectedBarangay!.code,
        businessDescription: _descriptionController.text.trim(),
        status: VendorApplicationStatus.pending,
        submittedAt: DateTime.now(),
      );
      await adminService.submitApplication(application);
      if (mounted) {
        setState(() {
          _existingApplication = Future.value(application);
        });
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not submit the application.');
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _statusLabel(VendorApplicationStatus status) {
    switch (status) {
      case VendorApplicationStatus.pending:
        return 'Pending admin review';
      case VendorApplicationStatus.approved:
        return 'Approved';
      case VendorApplicationStatus.rejected:
        return 'Rejected by admin';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final applicationFuture = _existingApplication;
    if (user == null || applicationFuture == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Apply as a Vendor')),
        body: const Center(child: Text('Sign in to apply as a vendor.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Apply as a Vendor')),
      body: FutureBuilder<VendorApplicationModel?>(
        future: applicationFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load your application: ${snapshot.error}'),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final existing = snapshot.data;
          if (existing != null) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: ListTile(
                    leading: Icon(
                      existing.status == VendorApplicationStatus.approved
                          ? Icons.verified
                          : Icons.hourglass_top,
                    ),
                    title: Text(_statusLabel(existing.status)),
                    subtitle: Text(
                      existing.reviewNote?.isNotEmpty == true
                          ? existing.reviewNote!
                          : existing.status == VendorApplicationStatus.pending
                          ? 'Your application is on file. An administrator will verify your ID and stall/market authorization outside the app.'
                          : 'Your application is on file. Contact an administrator if you need an update.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Application for ${existing.stallName}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  [
                    existing.marketName,
                    existing.barangay,
                    existing.city,
                    if (existing.province.isNotEmpty) existing.province,
                    if (existing.region.isNotEmpty) existing.region,
                  ].join(', '),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Applications are reviewed by an administrator. This account can submit only one application; please contact the administrator if it was rejected.',
                ),
              ],
            );
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Tell us about your stall',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'An administrator must verify your government ID and stall/market authorization outside the app before approval. Do not upload sensitive documents here. You cannot edit or resubmit after submitting.',
                ),
                const SizedBox(height: 20),
                TextFormField(
                  initialValue: user.displayName ?? '',
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Applicant'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: user.email ?? '',
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Account email'),
                ),
                const SizedBox(height: 12),
                _requiredField(_phoneController, 'Contact phone'),
                const SizedBox(height: 12),
                _requiredField(_stallController, 'Stall / business name'),
                const SizedBox(height: 12),
                DropdownButtonFormField<MarketSection>(
                  initialValue: _section,
                  decoration: const InputDecoration(labelText: 'Market section'),
                  items: MarketSection.values
                      .map(
                        (section) => DropdownMenuItem(
                          value: section,
                          child: Text(section.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _section = value);
                  },
                ),
                const SizedBox(height: 12),
                _requiredField(_marketController, 'Public market'),
                const SizedBox(height: 12),
                _locationDropdown(
                  label: 'Region',
                  value: _selectedRegion,
                  options: _regions,
                  enabled: !_isLoadingLocations && _regions.isNotEmpty,
                  isRequired: true,
                  hint: _isLoadingLocations && _regions.isEmpty
                      ? 'Loading regions...'
                      : 'Select a region',
                  onChanged: _selectRegion,
                ),
                const SizedBox(height: 12),
                _locationDropdown(
                  label: 'Province',
                  value: _selectedProvince,
                  options: _provinces,
                  enabled:
                      !_isLoadingLocations &&
                      _selectedRegion != null &&
                      _provinces.isNotEmpty,
                  isRequired: _provinces.isNotEmpty,
                  hint: _selectedRegion == null
                      ? 'Select a region first'
                      : _locationError != null && _provinces.isEmpty
                      ? 'Unable to load provinces'
                      : _provinces.isEmpty
                      ? 'Not used for this region'
                      : 'Select a province',
                  onChanged: _selectProvince,
                ),
                const SizedBox(height: 12),
                _locationDropdown(
                  label: 'City / municipality',
                  value: _selectedCity,
                  options: _cities,
                  enabled:
                      !_isLoadingLocations &&
                      _selectedRegion != null &&
                      _cities.isNotEmpty,
                  isRequired: true,
                  hint: _cities.isEmpty
                      ? 'Select a region and province first'
                      : 'Select a city / municipality',
                  onChanged: _selectCity,
                ),
                const SizedBox(height: 12),
                _locationDropdown(
                  label: 'Barangay',
                  value: _selectedBarangay,
                  options: _barangays,
                  enabled:
                      !_isLoadingLocations &&
                      _selectedCity != null &&
                      _barangays.isNotEmpty,
                  isRequired: true,
                  hint: _barangays.isEmpty
                      ? 'Select a city / municipality first'
                      : 'Select a barangay',
                  onChanged: (barangay) {
                    setState(() => _selectedBarangay = barangay);
                  },
                ),
                if (_locationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _locationError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  TextButton.icon(
                    onPressed: _isLoadingLocations ? null : _retryLocationLoad,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry address lookup'),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'What do you sell?',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please describe your products'
                      : null,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submitApplication,
                  child: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Submit for Admin Review'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  TextFormField _requiredField(
    TextEditingController controller,
    String label,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Required' : null,
    );
  }

  Widget _locationDropdown({
    required String label,
    required MarketLocationModel? value,
    required List<MarketLocationModel> options,
    required bool enabled,
    required bool isRequired,
    required String hint,
    required ValueChanged<MarketLocationModel?> onChanged,
  }) {
    return DropdownButtonFormField<MarketLocationModel>(
      key: ValueKey('$label:${value?.code ?? 'none'}:${options.length}'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      hint: Text(hint),
      items: options
          .map(
            (location) => DropdownMenuItem(
              value: location,
              child: Text(location.name),
            ),
          )
          .toList(),
      validator: isRequired && value == null ? (_) => 'Required' : null,
      onChanged: enabled ? onChanged : null,
    );
  }

}
