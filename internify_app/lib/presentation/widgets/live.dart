import 'package:flutter/material.dart';

import '../../app/app_container.dart';

/// Rebuilds its child whenever the app data changes.
///
/// Wrap any screen that reads from [app] so it refreshes after a service saves.
class Live extends StatelessWidget {
  const Live({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app.repo, builder: (context, _) => builder(context));
}
