import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/stall_model.dart';
import '../../models/vendor_application_model.dart';
import '../../services/firestore_admin_service.dart';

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
  final _cityController = TextEditingController();
  final _barangayController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imagePicker = ImagePicker();

  MarketSection _section = MarketSection.vegetables;
  XFile? _idProof;
  XFile? _stallProof;
  Future<VendorApplicationModel?>? _existingApplication;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _existingApplication = context
          .read<FirestoreAdminService>()
          .getApplication(user.uid);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _stallController.dispose();
    _marketController.dispose();
    _cityController.dispose();
    _barangayController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;
    if (_idProof == null || _stallProof == null) {
      _showMessage('Add a valid ID photo and a stall/market proof photo.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage('Sign in before submitting a vendor application.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final adminService = context.read<FirestoreAdminService>();
      final idProofPath = await _uploadProof(user.uid, 'id-proof', _idProof!);
      final stallProofPath = await _uploadProof(
        user.uid,
        'stall-proof',
        _stallProof!,
      );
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
        city: _cityController.text.trim(),
        barangay: _barangayController.text.trim(),
        businessDescription: _descriptionController.text.trim(),
        idProofPath: idProofPath,
        stallProofPath: stallProofPath,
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
        _showMessage(
          error.message ?? 'Could not submit the application. Try again later.',
        );
      }
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<String> _uploadProof(String uid, String name, XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      throw StateError('Each verification photo must be smaller than 10 MB.');
    }
    final contentType = file.mimeType;
    if (contentType != 'image/jpeg' && contentType != 'image/png') {
      throw StateError('Choose a JPG or PNG verification photo.');
    }
    final reference = FirebaseStorage.instance.ref(
      'vendor-applications/$uid/$name',
    );
    final upload = await reference.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return upload.ref.fullPath;
  }

  Future<void> _pickProof({required bool forId}) async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        setState(() {
          if (forId) {
            _idProof = image;
          } else {
            _stallProof = image;
          }
        });
      }
    } on FirebaseException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not select the photo.');
    } on PlatformException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not select the photo.');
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
                          : 'Your application is on file. Contact an administrator if you need an update.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Application for ${existing.stallName}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text('${existing.marketName}, ${existing.barangay}, ${existing.city}'),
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
                  'Upload clear photos of a valid ID and your stall or market authorization. An administrator will review them and contact you if needed. You cannot edit or resubmit after submitting.',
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
                _requiredField(_cityController, 'City / municipality'),
                const SizedBox(height: 12),
                _requiredField(_barangayController, 'Barangay'),
                const SizedBox(height: 12),
                _proofPicker(
                  label: 'Valid government ID',
                  file: _idProof,
                  onPressed: () => _pickProof(forId: true),
                ),
                const SizedBox(height: 12),
                _proofPicker(
                  label: 'Stall / market authorization proof',
                  file: _stallProof,
                  onPressed: () => _pickProof(forId: false),
                ),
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

  Widget _proofPicker({
    required String label,
    required XFile? file,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: _isSubmitting ? null : onPressed,
      icon: Icon(file == null ? Icons.add_a_photo_outlined : Icons.check_circle),
      label: Text(file == null ? 'Add $label' : '$label selected'),
    );
  }
}
