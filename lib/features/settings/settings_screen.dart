import 'package:material_ui/material_ui.dart';

import '../../ui/placeholder_view.dart';

/// Placeholder for Settings. Shown full-screen above the navigation shell.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: const PlaceholderView(
        icon: Icons.settings_outlined,
        title: 'Settings',
      ),
    );
  }
}
