import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';

void main() {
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
  runApp(const PrototypeApp());
}
