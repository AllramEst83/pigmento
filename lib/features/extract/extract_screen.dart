import 'package:material_ui/material_ui.dart';

import '../../ui/placeholder_view.dart';

/// Placeholder for the Extract tab.
class ExtractScreen extends StatelessWidget {
  const ExtractScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      icon: Icons.colorize_outlined,
      title: 'Extract',
    );
  }
}
