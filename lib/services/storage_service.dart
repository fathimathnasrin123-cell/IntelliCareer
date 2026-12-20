import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Allowed Firebase Storage directories matching `storage.rules`.
enum StorageCategory {
  profileImages(
    folder: 'profile_images',
    maxBytes: 5 * 1024 * 1024,
    allowedContentTypes: {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    },
    isUserScoped: true,
  ),
  resumes(
    folder: 'resumes',
    maxBytes: 10 * 1024 * 1024,
    allowedContentTypes: {
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    },
    isUserScoped: true,
  ),
  certificates(
    folder: 'certificates',
    maxBytes: 10 * 1024 * 1024,
    allowedContentTypes: {
      'pdf': 'application/pdf',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    },
    isUserScoped: true,
  ),
  studentDocuments(
    folder: 'student_documents',
    maxBytes: 15 * 1024 * 1024,
    allowedContentTypes: {
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    },
    isUserScoped: true,
  ),
  interviewRecordings(
    folder: 'interview_recordings',
    maxBytes: 50 * 1024 * 1024,
    allowedContentTypes: {
      'mp3': 'audio/mpeg',
      'm4a': 'audio/mp4',
      'wav': 'audio/wav',
      'ogg': 'audio/ogg',
      'aac': 'audio/aac',
      'webm': 'video/webm',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
    },
    isUserScoped: true,
  ),
  projectAssets(
    folder: 'project_assets',
    maxBytes: 10 * 1024 * 1024,
    allowedContentTypes: {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'svg': 'image/svg+xml',
      'pdf': 'application/pdf',
    },
    isUserScoped: false,
  );

  const StorageCategory({
    required this.folder,
    required this.maxBytes,
    required this.allowedContentTypes,
    required this.isUserScoped,
  });

  final String folder;
  final int maxBytes;
  final Map<String, String> allowedContentTypes;
  final bool isUserScoped;
}

class StorageUploadResult {
  const StorageUploadResult({
    required this.storagePath,
    required this.downloadUrl,
    required this.contentType,
    required this.sizeBytes,
  });

  final String storagePath;
  final String downloadUrl;
  final String contentType;
  final int sizeBytes;
}

class StorageServiceException implements Exception {
  const StorageServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Secure Firebase Cloud Storage service enforcing client-side validation
/// aligned with `storage.rules` (UID-scoped paths, MIME types, and size caps).
class StorageService {
  StorageService({
    required this.isFirebaseReady,
    this._storage,
    this._auth,
  });

  final bool isFirebaseReady;
  final FirebaseStorage? _storage;
  final FirebaseAuth? _auth;

  FirebaseStorage get _resolvedStorage => _storage ?? FirebaseStorage.instance;
  FirebaseAuth get _resolvedAuth => _auth ?? FirebaseAuth.instance;

  void _ensureReady() {
    if (!isFirebaseReady) {
      throw const StorageServiceException(
        'Firebase Storage is not configured yet. Configure Firebase for this platform first.',
      );
    }
  }

  /// Validates filename, extension, and size before contacting Firebase Storage.
  static String validateAndResolveContentType({
    required StorageCategory category,
    required String fileName,
    required int sizeBytes,
  }) {
    if (sizeBytes <= 0) {
      throw const StorageServiceException('Selected file is empty.');
    }
    if (sizeBytes > category.maxBytes) {
      final maxMb = (category.maxBytes / (1024 * 1024)).toStringAsFixed(0);
      throw StorageServiceException(
        'File exceeds maximum allowed size of ${maxMb}MB for ${category.folder}.',
      );
    }

    final cleanName = sanitizeFileName(fileName);
    final dotIndex = cleanName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == cleanName.length - 1) {
      throw const StorageServiceException(
        'File must include a valid file extension.',
      );
    }

    final ext = cleanName.substring(dotIndex + 1).toLowerCase();
    final contentType = category.allowedContentTypes[ext];
    if (contentType == null) {
      final allowed = category.allowedContentTypes.keys.join(', ');
      throw StorageServiceException(
        'Unsupported file type ".$ext". Allowed types: $allowed.',
      );
    }
    return contentType;
  }

  /// Strips path traversal characters and unsafe characters from filenames.
  static String sanitizeFileName(String rawName) {
    final trimmed = rawName.trim();
    final baseName = trimmed.split(RegExp(r'[/\\]')).last;
    final sanitized = baseName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (sanitized.isEmpty || sanitized == '.' || sanitized == '..') {
      throw const StorageServiceException('Invalid file name.');
    }
    return sanitized;
  }

  /// Builds a canonical Storage path matching `storage.rules`.
  static String buildStoragePath({
    required StorageCategory category,
    required String fileName,
    String? ownerUid,
  }) {
    final safeName = sanitizeFileName(fileName);
    if (!category.isUserScoped) {
      return '${category.folder}/$safeName';
    }
    if (ownerUid == null || ownerUid.trim().isEmpty) {
      throw const StorageServiceException(
        'Authenticated user UID is required for private uploads.',
      );
    }
    return '${category.folder}/${ownerUid.trim()}/$safeName';
  }

  /// Uploads bytes to Firebase Storage under the authenticated user's UID path.
  Future<StorageUploadResult> uploadBytes({
    required StorageCategory category,
    required String fileName,
    required Uint8List bytes,
    String? ownerUid,
    Map<String, String>? customMetadata,
  }) async {
    _ensureReady();

    final effectiveUid = category.isUserScoped
        ? (ownerUid ?? _resolvedAuth.currentUser?.uid)
        : null;
    if (category.isUserScoped && (effectiveUid == null || effectiveUid.isEmpty)) {
      throw const StorageServiceException(
        'You must be signed in to upload files.',
      );
    }

    final contentType = validateAndResolveContentType(
      category: category,
      fileName: fileName,
      sizeBytes: bytes.length,
    );

    final path = buildStoragePath(
      category: category,
      fileName: fileName,
      ownerUid: effectiveUid,
    );

    try {
      final ref = _resolvedStorage.ref(path);
      final metadata = SettableMetadata(
        contentType: contentType,
        customMetadata: {
          'ownerUid': ?effectiveUid,
          'category': category.folder,
          ...?customMetadata,
        },
      );

      final snapshot = await ref.putData(bytes, metadata);
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return StorageUploadResult(
        storagePath: path,
        downloadUrl: downloadUrl,
        contentType: contentType,
        sizeBytes: bytes.length,
      );
    } on FirebaseException catch (e) {
      throw StorageServiceException(_mapStorageError(e));
    }
  }

  Future<String> getDownloadUrl(String storagePath) async {
    _ensureReady();
    try {
      return await _resolvedStorage.ref(storagePath).getDownloadURL();
    } on FirebaseException catch (e) {
      throw StorageServiceException(_mapStorageError(e));
    }
  }

  Future<void> deleteFile(String storagePath) async {
    _ensureReady();
    try {
      await _resolvedStorage.ref(storagePath).delete();
    } on FirebaseException catch (e) {
      throw StorageServiceException(_mapStorageError(e));
    }
  }

  String _mapStorageError(FirebaseException e) {
    switch (e.code) {
      case 'unauthorized':
      case 'permission-denied':
        return 'You do not have permission to access this file.';
      case 'object-not-found':
        return 'The requested file was not found.';
      case 'canceled':
        return 'File upload was canceled.';
      case 'quota-exceeded':
        return 'Storage quota exceeded. Please contact an Administrator.';
      default:
        return e.message ?? 'Storage error (${e.code}).';
    }
  }
}
