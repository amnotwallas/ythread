import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'prototype/saved.dart';
import 'prototype/welcomed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['Atkinson Hyperlegible Next'],
      await rootBundle.loadString(
        'assets/fonts/atkinson_hyperlegible_next/OFL.txt',
      ),
    );
  });
  runApp(PrototypeApp(welcomed: await wasWelcomed(), saved: await readSaved()));
}
