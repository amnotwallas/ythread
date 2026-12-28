import 'package:flutter/services.dart';

/// What was written down, kept in one file that stays on the device and out of
/// its backups.
const savedChannel = MethodChannel('dev.wallas.ythread/saved');

/// What was read, and whether it is safe to write over it.
typedef Saved = ({String? text, bool writable});

const Saved nothingSaved = (text: null, writable: true);

Future<Saved> readSaved() async {
  try {
    final text = await savedChannel.invokeMethod<String>('read');
    return (text: text, writable: true);
  } on Exception {
    return (text: null, writable: false);
  }
}

Future<void> writeSaved(String text) async {
  try {
    await savedChannel.invokeMethod<void>('write', text);
  } on Exception {
    // The next change writes all of it again.
  }
}

/// Keeps a file that could not be read, so nothing is written over it. False if
/// it is still in the way.
Future<bool> setSavedAside() async {
  try {
    await savedChannel.invokeMethod<void>('setAside');
    return true;
  } on Exception {
    return false;
  }
}
