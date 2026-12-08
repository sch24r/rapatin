import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'core/di/service_locator.dart';
import 'core/startup_error.dart';

Future<void> main() async {
  // URL bersih (/booking/123) di web; tak berpengaruh di HP.
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await setupBackend();
  } catch (e) {
    runApp(StartupErrorApp(error: e));
    return;
  }
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const RapatinApp());
}
