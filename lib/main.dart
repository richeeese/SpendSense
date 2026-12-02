import 'package:material_ui/material_ui.dart';

import 'frontend/controllers/spendsense_controller.dart';
import 'frontend/screens/app_shell.dart';
import 'frontend/theme/app_style.dart';
import 'frontend/theme/app_theme.dart';

void main() {
  runApp(const SpendSenseApp());
}

/// Root SpendSense Flutter application hosting the 4 live-switchable UI style previews
/// (Emerald Glass, Lime Aura, Forest Ledger, Minty Mascot) with toggleable Light & Dark mode.
class SpendSenseApp extends StatefulWidget {
  const SpendSenseApp({super.key});

  @override
  State<SpendSenseApp> createState() => _SpendSenseAppState();
}

class _SpendSenseAppState extends State<SpendSenseApp> {
  late final SpendSenseController _controller;
  late SpendSenseStyle _appliedStyle;
  late ThemeMode _appliedThemeMode;

  @override
  void initState() {
    super.initState();
    _controller = SpendSenseController();
    _appliedStyle = _controller.style;
    _appliedThemeMode = _controller.themeMode;
    _controller.addListener(_handleThemeChange);
  }

  void _handleThemeChange() {
    if (_controller.style != _appliedStyle ||
        _controller.themeMode != _appliedThemeMode) {
      setState(() {
        _appliedStyle = _controller.style;
        _appliedThemeMode = _controller.themeMode;
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleThemeChange);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendSense',
      debugShowCheckedModeBanner: false,
      theme: SpendSenseTheme.build(_appliedStyle, Brightness.light),
      darkTheme: SpendSenseTheme.build(_appliedStyle, Brightness.dark),
      themeMode: _appliedThemeMode,
      home: SpendSenseAppShell(controller: _controller),
    );
  }
}
