import 'package:flutter/material.dart';

import 'app/app_container.dart';
import 'app/internify_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  app = await AppContainer.create();
  runApp(const InternifyApp());
}
