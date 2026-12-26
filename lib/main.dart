import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    for (final (name, path) in [
      ('Atkinson Hyperlegible Next', 'atkinson_hyperlegible_next'),
      ('Mona Sans', 'mona_sans'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/$path/OFL.txt'));
    }
  });
  runApp(const PrototypeApp());
}
