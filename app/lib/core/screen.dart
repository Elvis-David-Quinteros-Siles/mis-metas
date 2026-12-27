import 'package:flutter/services.dart';

const screenChannel = MethodChannel('mismetas/pantalla');

/// Impide que Android apague la pantalla (RF-21.6).
Future<void> keepScreenOn({required bool on}) async {
  try {
    await screenChannel.invokeMethod<void>('encendida', on);
  } on MissingPluginException {
    // En las pruebas no hay teléfono.
  }
}
