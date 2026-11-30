import 'package:flutter/foundation.dart';

/// `google-services.json` ve `GoogleService-Info.plist` içindeki proje.
class MineClashFirebase {
  static const databaseUrl =
      'https://mineclash-79f3b-default-rtdb.europe-west1.firebasedatabase.app';

  static const projectId = 'mineclash-79f3b';

  static const androidApiKey = 'AIzaSyB2HpU9FbYCpZmgC7aYzQCLcbtJyoprPKg';
  static const androidAppId = '1:869321121567:android:e67533444287d80da65a2a';

  static const iosApiKey = 'AIzaSyC4tEMOTCSaZlhxLTDqkswJpAxr0AjZ1Oo';
  static const iosAppId = '1:869321121567:ios:b58c46e6d0eccfa3a65a2a';

  static String get apiKey {
    if (kIsWeb) return androidApiKey;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => iosApiKey,
      _ => androidApiKey,
    };
  }
}
