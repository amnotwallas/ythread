import 'package:flutter/services.dart';

/// Whether the welcome was already seen. It is the only thing the prototype
/// keeps: an empty file that stays on the device and out of its backups.
const welcomedChannel = MethodChannel('dev.wallas.ythread/welcomed');

/// When in doubt the welcome shows again, which is better than not starting.
Future<bool> wasWelcomed() async {
  try {
    return await welcomedChannel.invokeMethod<bool>('read') ?? false;
  } on Exception {
    return false;
  }
}

Future<void> setWelcomed() async {
  try {
    await welcomedChannel.invokeMethod<void>('write');
  } on Exception {
    // Nothing to tell anyone: the welcome will show once more.
  }
}
