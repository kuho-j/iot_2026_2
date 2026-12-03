// api 키를 가져오기 위한 헤더
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ManifestHelper {
  static const MethodChannel _platform =
      MethodChannel('com.example.app.manifest');

  static Future<String?> getMetaData(
    String key, {
    bool treatEmptyAsNull = true,
  }) async {
    if (key.isEmpty) return null;

    try {
      final String? value = await _platform.invokeMethod<String>(
        'getMetaData',
        {'key': key},
      );

      if (value == null) return null;
      if (treatEmptyAsNull && value.trim().isEmpty) return null;
      return value;
    } on PlatformException catch (e) {
      debugPrint('ManifestHelper PlatformException: ${e.message}');
      return null;
    }
  }

  static Future<String?> getGoogleApiKey({bool treatEmptyAsNull = true}) {
    return getMetaData('googleAPIKey', treatEmptyAsNull: treatEmptyAsNull);
  }
}

