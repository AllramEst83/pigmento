import 'package:material_ui/material_ui.dart';

import '../tokens/pigmento_text.dart';
import '../tokens/pigmento_tokens.dart';

/// The app's one sentence about chart hex values.
const String approxNoteText =
    'Colours are approximate, sampled from the printed chart';

/// "≈ Colours are approximate…": shown once per screen that shows hex
/// values. Never dismissible.
class ApproxNote extends StatelessWidget {
  const ApproxNote({super.key, this.compact = false});

  /// "Hex approximate" for tight spaces.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            '≈',
            style: PigmentoText.dataSmall.copyWith(color: color),
          ),
        ),
        const SizedBox(width: Space.s2),
        Flexible(
          child: Text(
            compact ? 'Hex approximate' : approxNoteText,
            style: Theme.of(context).textTheme.bodySmall!
                .copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
