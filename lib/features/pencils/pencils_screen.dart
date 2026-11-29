import 'package:material_ui/material_ui.dart';

import '../../ui/placeholder_view.dart';

/// Placeholder for the My pencils tab.
class PencilsScreen extends StatelessWidget {
  const PencilsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      icon: Icons.edit_outlined,
      title: 'My pencils',
    );
  }
}
