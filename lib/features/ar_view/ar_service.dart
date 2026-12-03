
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ARStatus {
  supported,
  notSupported,
  installDeclined,
  error,
}

class ARService {
  static const MethodChannel _channel =
  MethodChannel('com.example.ar/arcore');

  static const String _unsupportedKey = 'ar_device_unsupported';

  static Future<ARStatus> checkAndRequestInstall() async {
    final prefs = await SharedPreferences.getInstance();

    // Check if this device was previously marked as unsupported.
    final wasUnsupported = prefs.getBool(_unsupportedKey) ?? false;

    if (wasUnsupported) {
      return ARStatus.notSupported;
    }

    try {
      final result = await _channel.invokeMethod<String>(
        'checkAndRequestInstall',
      );

      switch (result) {
        case 'installed':
          return ARStatus.supported;

        case 'unsupported':
          await prefs.setBool(_unsupportedKey, true);
          return ARStatus.notSupported;

        case 'declined':
          return ARStatus.installDeclined;

        default:
          return ARStatus.error;
      }
    } on PlatformException {
      return ARStatus.error;
    } on MissingPluginException {
      return ARStatus.error;
    }
  }
}
