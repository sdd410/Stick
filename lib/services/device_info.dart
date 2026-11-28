import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The phone maker, or '' when it cannot be read. Never throws.
Future<String> readDeviceManufacturer() async {
  try {
    return (await DeviceInfoPlugin().androidInfo).manufacturer;
  } catch (_) {
    return '';
  }
}

/// The Android release, like "16", or '' when it cannot be read. Never throws.
Future<String> readAndroidVersion() async {
  try {
    return (await DeviceInfoPlugin().androidInfo).version.release;
  } catch (_) {
    return '';
  }
}

/// The app version, like "1.2.0", or '' when it cannot be read. Never throws.
Future<String> readAppVersion() async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } catch (_) {
    return '';
  }
}
