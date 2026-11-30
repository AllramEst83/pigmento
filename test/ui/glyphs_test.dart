import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/ui/tokens/glyphs.dart';

void main() {
  for (final type in PigmentoGlyphType.values) {
    for (final size in [16.0, 24.0]) {
      testWidgets('$type paints at $size dp', (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: PigmentoGlyph(type, size: size, semanticLabel: 'g'),
            ),
          ),
        );
        expect(tester.getSize(find.byType(PigmentoGlyph)), Size(size, size));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a glyph without a label is hidden from semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: PigmentoGlyph(PigmentoGlyphType.gradeFar)),
      ),
    );
    expect(find.bySemanticsLabel('g'), findsNothing);
    handle.dispose();
  });
}
