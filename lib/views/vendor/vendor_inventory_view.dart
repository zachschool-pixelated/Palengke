import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/vendor_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../models/product_model.dart';
import '../../models/stall_model.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/notification_service.dart';
import '../../services/stall_image_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/stall_image_view.dart';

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
  final _imagePicker = ImagePicker();
  String? _stallId;
  StallModel? _stall;
  XFile? _productImage;
  Uint8List? _productImageBytes;
  String? _loadError;
  bool _isUpdatingStallImage = false;
  bool _isPickingProductImage = false;
  bool _isSubmittingProduct = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadVendorStall());
  }

  Future<void> _loadVendorStall() async {
    try {
      final authGateway = context.read<AuthGateway>();
      final vendorController = context.read<VendorController>();
      final stallImageService = context.read<StallImageService>();
      final stallId = await authGateway.getVendorStallId();
      if (stallId == null || stallId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _loadError = 'This account does not have an approved vendor stall.';
        });
        return;
      }
      final stall = await stallImageService.getOwnedStall(stallId);
      await vendorController.loadVendorWorkspace(stallId);
      if (!mounted) return;
      final userId = authGateway.currentUserId;
      if (userId != null && userId.isNotEmpty) {
        await OrderNotificationCoordinator.maybeOf(context)?.startForVendor(
          userId: userId,
          stallId: stallId,
        );
      }
      if (mounted) {
        setState(() {
          _stallId = stallId;
          _stall = stall;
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
    } on StateError catch (error) {
      if (mounted) setState(() => _loadError = error.message);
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
    if (_isSubmittingProduct || !_formKey.currentState!.validate()) return;

    setState(() => _isSubmittingProduct = true);
    String? uploadedImageUrl;
    try {
      final productImage = _productImage;
      if (productImage != null) {
        uploadedImageUrl = await context
            .read<StallImageService>()
            .uploadProductImage(stallId: stallId, image: productImage);
      }

      await vendor.saveProduct(
        stallId: stallId,
        name: _nameCtrl.text,
        unitLabel: _unitCtrl.text,
        pricePerUnit: double.parse(_priceCtrl.text),
        stockCount: int.parse(_stockCtrl.text),
        imageUrl: uploadedImageUrl,
      );

      _nameCtrl.clear();
      _priceCtrl.clear();
      _stockCtrl.clear();
      if (mounted) {
        setState(() {
          _productImage = null;
          _productImageBytes = null;
        });
      }

      if (mounted) {
        _showMessage('Morning item published!');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        final message = error.message ?? 'Could not save product.';
        _showMessage(_withImageUploadWarning(message, uploadedImageUrl));
      }
    } on PlatformException catch (error) {
      if (mounted) {
        final message = error.message ?? 'Could not read the selected photo.';
        _showMessage(_withImageUploadWarning(message, uploadedImageUrl));
      }
    } on StateError catch (error) {
      if (mounted) {
        _showMessage(_withImageUploadWarning(error.message, uploadedImageUrl));
      }
    } finally {
      if (mounted) setState(() => _isSubmittingProduct = false);
    }
  }

  Future<void> _pickProductImage() async {
    if (_isPickingProductImage || _isSubmittingProduct) return;
    setState(() => _isPickingProductImage = true);
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (mounted) {
        setState(() {
          _productImage = image;
          _productImageBytes = bytes;
        });
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not select the product photo.');
      }
    } finally {
      if (mounted) setState(() => _isPickingProductImage = false);
    }
  }

  void _removeProductImage() {
    setState(() {
      _productImage = null;
      _productImageBytes = null;
    });
  }

  String _withImageUploadWarning(String message, String? uploadedImageUrl) =>
      uploadedImageUrl == null
      ? message
      : '$message The uploaded photo may remain in the Cloudinary media library.';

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
        imageUrl: product.imageUrl,
      );
    } on FirebaseException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not update stock.');
    }
  }

  Future<void> _pickStallImage() async {
    final stallId = _stallId;
    if (stallId == null) return;
    final stallImageService = context.read<StallImageService>();

    setState(() => _isUpdatingStallImage = true);
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image == null) return;

      final result = await stallImageService.uploadStallImage(
        stallId: stallId,
        image: image,
      );
      final stall = await stallImageService.getOwnedStall(stallId);
      if (mounted) {
        setState(() => _stall = stall);
        _showMessage(
          result.cleanupWarning == null
              ? 'Stall photo updated.'
              : 'Photo updated, but the previous photo could not be removed: '
                    '${result.cleanupWarning}',
        );
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not upload the stall photo.');
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not select the stall photo.');
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isUpdatingStallImage = false);
    }
  }

  Future<void> _removeStallImage() async {
    final stallId = _stallId;
    if (stallId == null) return;
    final stallImageService = context.read<StallImageService>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove stall photo?'),
        content: const Text('The section sample image will be shown instead.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove photo'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _isUpdatingStallImage = true);
    try {
      final result = await stallImageService.removeStallImage(stallId);
      final stall = await stallImageService.getOwnedStall(stallId);
      if (mounted) {
        setState(() => _stall = stall);
        _showMessage(
          result.cleanupWarning == null
              ? 'Stall photo removed.'
              : 'Photo removed, but the stored image could not be deleted: '
                    '${result.cleanupWarning}',
        );
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not remove the stall photo.');
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isUpdatingStallImage = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await OrderNotificationCoordinator.maybeOf(context)?.stop();
      if (!mounted) return;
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
            if (_stall != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Stall Photo',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StallImageView(stall: _stall!, height: 170),
                      const SizedBox(height: 8),
                      Text(
                        _stall!.imageUrl == null
                            ? 'A section sample is shown until you add a photo.'
                            : 'Your stall photo is shown to market visitors.',
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isUpdatingStallImage
                                ? null
                                : _pickStallImage,
                            icon: _isUpdatingStallImage
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.photo_library_outlined),
                            label: Text(
                              _stall!.imageUrl == null
                                  ? 'Add photo'
                                  : 'Replace photo',
                            ),
                          ),
                          if (_stall!.imageUrl != null)
                            TextButton.icon(
                              onPressed: _isUpdatingStallImage
                                  ? null
                                  : _removeStallImage,
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Remove'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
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
                      Text(
                        'Product photo (optional)',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      if (_productImageBytes == null)
                        OutlinedButton.icon(
                          onPressed:
                              _isPickingProductImage || _isSubmittingProduct
                              ? null
                              : _pickProductImage,
                          icon: _isPickingProductImage
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.add_photo_alternate_outlined),
                          label: const Text('Add product photo'),
                        )
                      else
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                _productImageBytes!,
                                width: 84,
                                height: 84,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed:
                                        _isPickingProductImage ||
                                            _isSubmittingProduct
                                        ? null
                                        : _pickProductImage,
                                    icon: const Icon(
                                      Icons.photo_library_outlined,
                                    ),
                                    label: const Text('Change'),
                                  ),
                                  TextButton.icon(
                                    onPressed: _isSubmittingProduct
                                        ? null
                                        : _removeProductImage,
                                    icon: const Icon(Icons.delete_outline),
                                    label: const Text('Remove'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final fields = [
                            TextFormField(
                              controller: _priceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Price (₱)',
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Valid price'
                                  : null,
                            ),
                            TextFormField(
                              controller: _unitCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Unit (kg / bundle)',
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                            TextFormField(
                              controller: _stockCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Stock',
                              ),
                              validator: (v) => int.tryParse(v ?? '') == null
                                  ? 'Integer'
                                  : null,
                            ),
                          ];
                          if (constraints.maxWidth < 520) {
                            return Column(
                              children: [
                                fields[0],
                                const SizedBox(height: 10),
                                fields[1],
                                const SizedBox(height: 10),
                                fields[2],
                              ],
                            );
                          }
                          return Row(
                            children: [
                              for (
                                var index = 0;
                                index < fields.length;
                                index++
                              ) ...[
                                if (index > 0) const SizedBox(width: 8),
                                Expanded(child: fields[index]),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _isSubmittingProduct
                            ? null
                            : () => _submitProduct(vendor, stallId),
                        icon: _isSubmittingProduct
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.publish),
                        label: Text(
                          _isSubmittingProduct
                              ? 'Publishing...'
                              : 'Publish to Price Board',
                        ),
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
