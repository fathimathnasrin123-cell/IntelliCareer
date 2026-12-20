import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase options for IntelliCareer (project ID: `intellicareer-8fc5f`).
///
/// Do NOT hardcode real API secrets into version control.
/// Run `flutterfire configure --project=intellicareer-8fc5f` once Firebase CLI
/// and FlutterFire CLI are installed, OR pass `--dart-define` values at
/// build/run time (see `backend/.env.example` and documentation).
class DefaultFirebaseOptions {
  static const String defaultProjectId = 'intellicareer-8fc5f';
  static const String defaultProjectNumber = '21557957840';

  static const String _webApiKey = String.fromEnvironment(
    'FIREBASE_WEB_API_KEY',
    defaultValue: 'AIzaSyBxXSjoPm896szAxdYMAUx3j7J57T4RmJE',
  );
  static const String _webAppId = String.fromEnvironment(
    'FIREBASE_WEB_APP_ID',
    defaultValue: '1:21557957840:web:0fb97e31bc8a4e4ffbfad5',
  );
  static const String _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: defaultProjectId,
  );
  static const String _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: defaultProjectNumber,
  );
  static const String _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: 'intellicareer-8fc5f.firebasestorage.app',
  );
  static const String _authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'intellicareer-8fc5f.firebaseapp.com',
  );
  static const String _androidApiKey = String.fromEnvironment(
    'FIREBASE_ANDROID_API_KEY',
    defaultValue: 'AIzaSyAxtjfTM3AYgc5HRdlaa0kE-e2Ho3EJjeQ',
  );
  static const String _androidAppId = String.fromEnvironment(
    'FIREBASE_ANDROID_APP_ID',
    defaultValue: '1:21557957840:android:cfd84f5094b23a7bfbfad5',
  );

  static bool get isConfigured {
    if (kIsWeb) {
      return _webApiKey.isNotEmpty &&
          _webAppId.isNotEmpty &&
          _projectId.isNotEmpty &&
          _messagingSenderId.isNotEmpty &&
          _authDomain.isNotEmpty;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _androidApiKey.isNotEmpty &&
          _androidAppId.isNotEmpty &&
          _projectId.isNotEmpty &&
          _messagingSenderId.isNotEmpty;
    }
    return false;
  }

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: _webApiKey,
        appId: _webAppId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
        authDomain: _authDomain,
        storageBucket: _storageBucket,
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const FirebaseOptions(
          apiKey: _androidApiKey,
          appId: _androidAppId,
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          storageBucket: _storageBucket,
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are only configured for Web and Android in IntelliCareer.',
        );
    }
  }
}
