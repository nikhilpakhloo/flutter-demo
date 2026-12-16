
import 'package:flutter/services.dart';

class NativeService {
  static const MethodChannel _channel =
      MethodChannel('get_battery');

  static Future<int> getBatteryLevel() async {
    final result = await _channel.invokeMethod<int>(
      'getBatteryLevel',
    );

    return result ?? -1;
  }
}
