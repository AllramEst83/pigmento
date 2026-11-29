import 'package:material_ui/material_ui.dart';

import '../../ui/placeholder_view.dart';

/// Placeholder for the Wheel tab.
class WheelScreen extends StatelessWidget {
  const WheelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(icon: Icons.palette_outlined, title: 'Wheel');
  }
}
