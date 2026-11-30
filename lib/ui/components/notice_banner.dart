import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';
import '../tokens/glyphs.dart';
import '../tokens/pigmento_tokens.dart';

enum NoticeKind { warning, notOwned, info, error }

/// An inline notice in the content column: warning (low chroma), not owned
/// (saved swatch), info or error. Not a `MaterialBanner`: it never moves
/// the app bar.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.kind,
    this.lead,
    required this.body,
    this.action,
  });

  final NoticeKind kind;

  /// Bold first words, if any.
  final String? lead;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = context.pigmento;
    final (Color bg, Color border, Color fg, Color glyphColor) = switch (kind) {
      NoticeKind.warning || NoticeKind.notOwned => (
        p.warningContainer,
        p.gradeFar,
        p.onWarningContainer,
        p.gradeFar,
      ),
      NoticeKind.info => (
        scheme.surfaceContainerLow,
        scheme.outlineVariant,
        scheme.onSurface,
        scheme.onSurfaceVariant,
      ),
      NoticeKind.error => (
        scheme.errorContainer,
        scheme.errorContainer,
        scheme.onErrorContainer,
        scheme.onErrorContainer,
      ),
    };
    final glyph = switch (kind) {
      NoticeKind.warning => PigmentoGlyph(
        PigmentoGlyphType.gradeFar,
        size: 20,
        color: glyphColor,
      ),
      NoticeKind.notOwned => PigmentoGlyph(
        PigmentoGlyphType.notOwned,
        size: 20,
        color: glyphColor,
      ),
      NoticeKind.info => Icon(Icons.info_outline, size: 20, color: glyphColor),
      NoticeKind.error => Icon(
        Icons.error_outline,
        size: 20,
        color: glyphColor,
      ),
    };
    final style = Theme.of(context).textTheme.bodyMedium!.copyWith(color: fg);
    final banner = DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                glyph,
                const SizedBox(width: Space.s3),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (lead != null)
                          TextSpan(
                            text: '$lead ',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        TextSpan(text: body),
                      ],
                    ),
                    style: style,
                  ),
                ),
              ],
            ),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: Space.s2, left: 32),
                child: action,
              ),
          ],
        ),
      ),
    );
    if (kind == NoticeKind.error) {
      return Semantics(liveRegion: true, child: banner);
    }
    return banner;
  }
}
