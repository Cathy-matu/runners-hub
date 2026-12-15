import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'configs/routes.dart';
import 'controllers/app_controller.dart';
import 'configs/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Dark status-bar icons over the light UI.
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay);
  runApp(const RunnersHubApp());
}

/// Root widget. Owns the single [AppController] and exposes it to the whole tree
/// through [AppScope] (an InheritedNotifier, so no extra packages are needed).
class RunnersHubApp extends StatefulWidget {
  const RunnersHubApp({super.key});

  @override
  State<RunnersHubApp> createState() => _RunnersHubAppState();
}

class _RunnersHubAppState extends State<RunnersHubApp> {
  final AppController _state = AppController();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: _state,
      child: MaterialApp(
        title: 'Runners Hub',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        // '/' resolves to the runner onboarding page (see Routes.generate).
        onGenerateRoute: (settings) => Routes.generate(settings, _state),
      ),
    );
  }
}
