import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/stall_model.dart';

class StallImageService {
  StallImageService({
    this.firestore,
    this.storage,
    this.auth,
  });

  final FirebaseFirestore? firestore;
  final FirebaseStorage? storage;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage => storage ?? FirebaseStorage.instance;
  FirebaseAuth get _auth => auth ?? FirebaseAuth.instance;

  Future<StallModel> getOwnedStall(String stallId) async {
    final snapshot = await _getOwnedStall(stallId);
    return StallModel.fromJson({...snapshot.data()!, 'id': snapshot.id});
  }

  Future<StallImageUpdateResult> uploadStallImage({
    required String stallId,
    required XFile image,
  }) async {
    final stallRef = _ownedStallReference(stallId);
    final current = await _getOwnedStall(stallId);

    final contentType = _contentTypeFor(image);
    final bytes = await image.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      throw StateError('Choose a stall photo smaller than 10 MB.');
    }

    final extension = contentType == 'image/png' ? 'png' : 'jpg';
    final storagePath =
        'stall-images/$stallId/image-${DateTime.now().millisecondsSinceEpoch}.$extension';
    final imageRef = _storage.ref(storagePath);
    final upload = await imageRef.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    final oldStoragePath = current.data()?['imageStoragePath'] as String?;

    try {
      final imageUrl = await upload.ref.getDownloadURL();
      await stallRef.update({
        'imageUrl': imageUrl,
        'imageStoragePath': storagePath,
      });
    } on FirebaseException catch (error, stackTrace) {
      final cleanupError = await _deleteImage(storagePath);
      if (cleanupError != null) {
        throw StateError(
          'Could not save the stall photo: ${error.message ?? error.code}. '
          'The temporary upload could not be removed: $cleanupError',
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }

    return StallImageUpdateResult(
      cleanupWarning: await _deleteImage(oldStoragePath),
    );
  }

  Future<StallImageUpdateResult> removeStallImage(String stallId) async {
    final stallRef = _ownedStallReference(stallId);
    final current = await _getOwnedStall(stallId);

    final oldStoragePath = current.data()?['imageStoragePath'] as String?;
    await stallRef.update({
      'imageUrl': FieldValue.delete(),
      'imageStoragePath': FieldValue.delete(),
    });

    return StallImageUpdateResult(
      cleanupWarning: await _deleteImage(oldStoragePath),
    );
  }

  DocumentReference<Map<String, dynamic>> _ownedStallReference(
    String stallId,
  ) {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before managing your stall photo.');
    }
    return _db.collection('stalls').doc(stallId);
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getOwnedStall(
    String stallId,
  ) async {
    final snapshot = await _ownedStallReference(stallId).get();
    if (!snapshot.exists) throw StateError('Vendor stall not found.');
    if (snapshot.data()?['vendorId'] != _auth.currentUser?.uid) {
      throw StateError('You can only manage your own stall photo.');
    }
    return snapshot;
  }

  String _contentTypeFor(XFile image) {
    final contentType = image.mimeType?.toLowerCase();
    if (contentType == 'image/jpeg' || contentType == 'image/png') {
      return contentType!;
    }
    if (contentType != null) {
      throw StateError('Choose a JPG or PNG stall photo.');
    }

    final extension = image.name.split('.').last.toLowerCase();
    if (extension == 'jpg' || extension == 'jpeg') return 'image/jpeg';
    if (extension == 'png') return 'image/png';
    throw StateError('Choose a JPG or PNG stall photo.');
  }

  Future<String?> _deleteImage(String? storagePath) async {
    if (storagePath == null || storagePath.isEmpty) return null;
    try {
      await _storage.ref(storagePath).delete();
      return null;
    } on FirebaseException catch (error) {
      return error.message ?? error.code;
    }
  }
}

class StallImageUpdateResult {
  const StallImageUpdateResult({this.cleanupWarning});

  final String? cleanupWarning;
}
