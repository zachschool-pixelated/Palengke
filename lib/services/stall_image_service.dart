import 'dart:typed_data';

import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../models/stall_model.dart';

class StallImageService {
  StallImageService({this.firestore, this.auth, this.cloudinary});

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;
  final CloudinaryPublic? cloudinary;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => auth ?? FirebaseAuth.instance;
  CloudinaryPublic get _cloudinary =>
      cloudinary ?? CloudinaryPublic('smbcus4l', 'palengkego', cache: false);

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

    final contentType = _contentTypeFor(image, imageLabel: 'stall photo');
    final bytes = await _readImageBytes(image, imageLabel: 'stall photo');

    final extension = contentType == 'image/png' ? 'png' : 'jpg';
    final identifier =
        'stall-$stallId-${DateTime.now().millisecondsSinceEpoch}.$extension';
    final oldStoragePath = current.data()?['imageStoragePath'] as String?;
    final oldImageUrl = current.data()?['imageUrl'] as String?;

    final imageUrl = await _uploadCloudinaryImage(
      bytes: bytes,
      identifier: identifier,
      folder: 'palengkego/stalls',
      imageLabel: 'stall photo',
    );

    try {
      await stallRef.update({
        'imageUrl': imageUrl,
        'imageStoragePath': FieldValue.delete(),
      });
    } on FirebaseException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        StateError(
          'The photo uploaded, but could not be linked to the stall: '
          '${error.message ?? error.code}. The Cloudinary image may remain '
          'in your media library.',
        ),
        stackTrace,
      );
    }

    return StallImageUpdateResult(
      cleanupWarning: _cleanupWarning(oldStoragePath, oldImageUrl),
    );
  }

  Future<String> uploadProductImage({
    required String stallId,
    required XFile image,
  }) async {
    await _getOwnedStall(stallId);
    final contentType = _contentTypeFor(image, imageLabel: 'product photo');
    final bytes = await _readImageBytes(image, imageLabel: 'product photo');
    final extension = contentType == 'image/png' ? 'png' : 'jpg';
    final identifier =
        'product-$stallId-${DateTime.now().microsecondsSinceEpoch}.$extension';

    return _uploadCloudinaryImage(
      bytes: bytes,
      identifier: identifier,
      folder: 'palengkego/products/$stallId',
      imageLabel: 'product photo',
    );
  }

  Future<StallImageUpdateResult> removeStallImage(String stallId) async {
    final stallRef = _ownedStallReference(stallId);
    final current = await _getOwnedStall(stallId);
    final oldStoragePath = current.data()?['imageStoragePath'] as String?;
    final oldImageUrl = current.data()?['imageUrl'] as String?;
    await stallRef.update({
      'imageUrl': FieldValue.delete(),
      'imageStoragePath': FieldValue.delete(),
    });

    return StallImageUpdateResult(
      cleanupWarning: _cleanupWarning(oldStoragePath, oldImageUrl),
    );
  }

  DocumentReference<Map<String, dynamic>> _ownedStallReference(String stallId) {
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

  String _contentTypeFor(
    XFile image, {
    required String imageLabel,
  }) {
    final contentType = image.mimeType?.toLowerCase();
    if (contentType == 'image/jpeg' || contentType == 'image/png') {
      return contentType!;
    }
    if (contentType != null) {
      throw StateError('Choose a JPG or PNG $imageLabel.');
    }

    final extension = image.name.split('.').last.toLowerCase();
    if (extension == 'jpg' || extension == 'jpeg') return 'image/jpeg';
    if (extension == 'png') return 'image/png';
    throw StateError('Choose a JPG or PNG $imageLabel.');
  }

  Future<Uint8List> _readImageBytes(
    XFile image, {
    required String imageLabel,
  }) async {
    final bytes = await image.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      throw StateError('Choose a $imageLabel smaller than 10 MB.');
    }
    return bytes;
  }

  Future<String> _uploadCloudinaryImage({
    required Uint8List bytes,
    required String identifier,
    required String folder,
    required String imageLabel,
  }) async {
    try {
      final response = await _cloudinary.uploadFile(
        CloudinaryFile.fromBytesData(
          bytes,
          identifier: identifier,
          folder: folder,
          resourceType: CloudinaryResourceType.Image,
        ),
      );
      final imageUrl = response.secureUrl;
      if (!imageUrl.startsWith(
        'https://res.cloudinary.com/smbcus4l/image/upload/',
      )) {
        throw StateError('Cloudinary returned an invalid $imageLabel URL.');
      }
      return imageUrl;
    } on CloudinaryException catch (error) {
      throw StateError(
        error.message ?? 'Cloudinary could not upload the $imageLabel.',
      );
    } on DioException catch (error) {
      throw StateError(
        error.message ??
            'Could not upload the $imageLabel. Check your connection.',
      );
    }
  }

  bool _isCloudinaryImage(String? imageUrl) =>
      imageUrl?.startsWith(
        'https://res.cloudinary.com/smbcus4l/image/upload/',
      ) ??
      false;

  String? _cleanupWarning(String? oldStoragePath, String? oldImageUrl) {
    if (oldStoragePath?.isNotEmpty == true) {
      return 'The previous Firebase Storage image may remain in its bucket.';
    }
    if (_isCloudinaryImage(oldImageUrl)) {
      return 'The previous Cloudinary image remains in your media library.';
    }
    return null;
  }
}

class StallImageUpdateResult {
  const StallImageUpdateResult({this.cleanupWarning});

  final String? cleanupWarning;
}
