import 'package:flutter_test/flutter_test.dart';
import 'package:intellicareer/services/storage_service.dart';

void main() {
  group('StorageService validation & path building', () {
    test('builds UID-scoped path for private categories and sanitizes name', () {
      final path = StorageService.buildStoragePath(
        category: StorageCategory.resumes,
        ownerUid: 'uid-123',
        fileName: '../../evil resume (final).pdf',
      );
      expect(path, 'resumes/uid-123/evil_resume__final_.pdf');
    });

    test('builds shared path for project assets', () {
      final path = StorageService.buildStoragePath(
        category: StorageCategory.projectAssets,
        fileName: 'campus-banner.png',
      );
      expect(path, 'project_assets/campus-banner.png');
    });

    test('requires ownerUid for private categories', () {
      expect(
        () => StorageService.buildStoragePath(
          category: StorageCategory.certificates,
          fileName: 'cert.pdf',
        ),
        throwsA(isA<StorageServiceException>()),
      );
    });

    test('resolves valid MIME types and rejects unsupported extensions', () {
      expect(
        StorageService.validateAndResolveContentType(
          category: StorageCategory.resumes,
          fileName: 'resume.pdf',
          sizeBytes: 1024,
        ),
        'application/pdf',
      );

      expect(
        () => StorageService.validateAndResolveContentType(
          category: StorageCategory.profileImages,
          fileName: 'malware.exe',
          sizeBytes: 1024,
        ),
        throwsA(isA<StorageServiceException>()),
      );
    });

    test('rejects empty files and oversized uploads', () {
      expect(
        () => StorageService.validateAndResolveContentType(
          category: StorageCategory.profileImages,
          fileName: 'avatar.png',
          sizeBytes: 0,
        ),
        throwsA(isA<StorageServiceException>()),
      );

      expect(
        () => StorageService.validateAndResolveContentType(
          category: StorageCategory.profileImages,
          fileName: 'avatar.png',
          sizeBytes: 6 * 1024 * 1024,
        ),
        throwsA(isA<StorageServiceException>()),
      );
    });
  });
}
