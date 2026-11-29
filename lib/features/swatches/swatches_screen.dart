import 'package:material_ui/material_ui.dart';

import '../../ui/placeholder_view.dart';

/// Placeholder for the Swatches tab.
class SwatchesScreen extends StatelessWidget {
  const SwatchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      icon: Icons.grid_view_outlined,
      title: 'Swatches',
    );
  }
}
