import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/vendor_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/product_model.dart';
import '../../services/firebase_auth_service.dart';
import '../widgets/app_logo.dart';

/// Vendor screen to post morning prices per kg/bundle and update stock counts.
class VendorInventoryView extends StatefulWidget {
  const VendorInventoryView({super.key});

  @override
  State<VendorInventoryView> createState() => _VendorInventoryViewState();
}

class _VendorInventoryViewState extends State<VendorInventoryView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _unitCtrl = TextEditingController(text: 'kg');
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  String? _stallId;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadVendorStall());
  }

  Future<void> _loadVendorStall() async {
    try {
      final authGateway = context.read<AuthGateway>();
      final vendorController = context.read<VendorController>();
      final stallId = await authGateway.getVendorStallId();
      if (stallId == null || stallId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _loadError = 'This account does not have an approved vendor stall.';
        });
        return;
      }
      await vendorController.loadVendorWorkspace(stallId);
      if (mounted) {
        setState(() {
          _stallId = stallId;
          _loadError = vendorController.loadError;
        });
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(
          () => _loadError =
              error.message ?? 'Could not load vendor account details.',
        );
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _unitCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitProduct(VendorController vendor, String stallId) async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await vendor.saveProduct(
        stallId: stallId,
        name: _nameCtrl.text,
        unitLabel: _unitCtrl.text,
        pricePerUnit: double.parse(_priceCtrl.text),
        stockCount: int.parse(_stockCtrl.text),
      );

      _nameCtrl.clear();
      _priceCtrl.clear();
      _stockCtrl.clear();

      if (mounted) {
        _showMessage('Morning price & stock updated!');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not save product.');
      }
    }
  }

  Future<void> _quickRestock(
    VendorController vendor,
    ProductModel product,
  ) async {
    try {
      await vendor.saveProduct(
        stallId: product.stallId,
        existingProductId: product.id,
        name: product.name,
        unitLabel: product.unitLabel,
        pricePerUnit: product.pricePerUnit,
        stockCount: product.stockCount + 5,
      );
    } on FirebaseException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not update stock.');
    }
  }

  Future<void> _signOut() async {
    try {
      final authGateway = context.read<AuthGateway>();
      await authGateway.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) _showMessage(firebaseAuthErrorMessage(error));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final vendor = context.watch<VendorController>();
    final stallId = _stallId;

    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Morning Inventory & Prices'),
        actions: [
          IconButton(
            tooltip: 'Packing checklist',
            icon: const Icon(Icons.checklist),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.vendorChecklist),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (_loadError != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_loadError!),
              ),
            )
          else if (stallId == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Post Morning Item',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Product Name (e.g. Talong)',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Price (₱)',
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Valid price'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _unitCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Unit (kg / bundle)',
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _stockCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Stock',
                              ),
                              validator: (v) => int.tryParse(v ?? '') == null
                                  ? 'Integer'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _submitProduct(vendor, stallId),
                        icon: const Icon(Icons.publish),
                        label: const Text('Publish to Price Board'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Current Stall Inventory',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            ...vendor.inventory.map((product) {
              return Card(
                child: ListTile(
                  title: Text(product.name),
                  subtitle: Text(
                    '₱${product.pricePerUnit.toStringAsFixed(2)} / ${product.unitLabel} • '
                    'Stock: ${product.stockCount}',
                  ),
                  trailing: TextButton(
                    onPressed: () => _quickRestock(vendor, product),
                    child: const Text('+5 Stock'),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
