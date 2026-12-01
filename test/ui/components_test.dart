import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/matching/match_thresholds.dart';
import 'package:pigmento/ui/components/approx_note.dart';
import 'package:pigmento/ui/components/controls_panel.dart';
import 'package:pigmento/ui/components/empty_state.dart';
import 'package:pigmento/ui/components/grade_badge.dart';
import 'package:pigmento/ui/components/harmony_slot_card.dart';
import 'package:pigmento/ui/components/match_row.dart';
import 'package:pigmento/ui/components/notice_banner.dart';
import 'package:pigmento/ui/components/pencil_swatch.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';
import 'package:pigmento/ui/themes/graphite_light.dart';
import 'package:pigmento/ui/tokens/glyphs.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool light = false,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(light ? graphiteLight : graphiteDark),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('GradeBadge', () {
    for (final (grade, word, glyph) in [
      (MatchGrade.great, 'GREAT', PigmentoGlyphType.gradeGreat),
      (MatchGrade.close, 'CLOSE', PigmentoGlyphType.gradeClose),
      (MatchGrade.far, 'FAR', PigmentoGlyphType.gradeFar),
    ]) {
      testWidgets('$grade shows glyph, word and ΔE', (tester) async {
        await _pump(tester, GradeBadge(grade: grade, deltaE: 7.62));
        expect(find.text(word), findsOneWidget);
        expect(find.text('7.6'), findsOneWidget);
        expect(
          tester.widget<PigmentoGlyph>(find.byType(PigmentoGlyph)).type,
          glyph,
        );
      });
    }

    testWidgets('is announced as words', (tester) async {
      final h = tester.ensureSemantics();
      await _pump(
        tester,
        const GradeBadge(grade: MatchGrade.close, deltaE: 7.6),
      );
      expect(find.bySemanticsLabel('Close match, delta E 7.6'), findsOneWidget);
      h.dispose();
    });

    testWidgets('grade colours are never the error colour', (tester) async {
      for (final light in [false, true]) {
        await _pump(
          tester,
          const GradeBadge(grade: MatchGrade.far, deltaE: 12),
          light: light,
        );
        final ctx = tester.element(find.byType(GradeBadge));
        for (final g in MatchGrade.values) {
          expect(gradeColor(ctx, g), isNot(Theme.of(ctx).colorScheme.error));
        }
      }
    });
  });

  group('PencilSwatch', () {
    testWidgets('every state renders in both themes', (tester) async {
      for (final light in [false, true]) {
        for (final state in PencilSwatchState.values) {
          await _pump(
            tester,
            PencilSwatch(
              color: const Color(0xFFDB1F26),
              state: state,
              selected: state == PencilSwatchState.normal,
            ),
            light: light,
          );
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('not owned carries the slashed glyph', (tester) async {
      await _pump(
        tester,
        const PencilSwatch(
          color: Color(0xFFDB1F26),
          state: PencilSwatchState.notOwned,
        ),
      );
      expect(
        tester.widget<PigmentoGlyph>(find.byType(PigmentoGlyph)).type,
        PigmentoGlyphType.notOwned,
      );
    });

    testWidgets('a photo pair shows both colours', (tester) async {
      await _pump(
        tester,
        const PencilSwatch(
          color: Color(0xFFDB1F26),
          photoColor: Color(0xFF00FF00),
        ),
      );
      final fills = tester
          .widgetList<ColoredBox>(find.byType(ColoredBox))
          .map((b) => b.color);
      expect(
        fills,
        containsAll([const Color(0xFF00FF00), const Color(0xFFDB1F26)]),
      );
    });
  });

  testWidgets('ApproxNote shows the one sentence', (tester) async {
    await _pump(tester, const ApproxNote());
    expect(find.text(approxNoteText), findsOneWidget);
    expect(find.text('≈'), findsOneWidget);
    await _pump(tester, const ApproxNote(compact: true));
    expect(find.text('Hex approximate'), findsOneWidget);
  });

  testWidgets('NoticeBanner shows lead, body and action', (tester) async {
    var tapped = false;
    await _pump(
      tester,
      NoticeBanner(
        kind: NoticeKind.notOwned,
        lead: '2 pencils',
        body: 'are no longer in your collection.',
        action: OutlinedButton(
          onPressed: () => tapped = true,
          child: const Text('Re-match to my pencils'),
        ),
      ),
    );
    expect(
      find.textContaining('are no longer in your collection.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Re-match to my pencils'));
    expect(tapped, isTrue);
  });

  testWidgets('EmptyState.error offers Retry', (tester) async {
    var retried = false;
    await _pump(
      tester,
      EmptyState.error(
        title: 'Could not load your swatches',
        error: 'disk full',
        onRetry: () => retried = true,
      ),
    );
    expect(find.text('Could not load your swatches'), findsOneWidget);
    expect(find.text('disk full'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets('SkeletonList is static with reduced motion', (tester) async {
    await _pump(
      tester,
      const SkeletonList(label: 'Extracting colours…'),
      reduceMotion: true,
    );
    expect(find.text('Extracting colours…'), findsOneWidget);
    // A repeating shimmer would never settle.
    await tester.pumpAndSettle();
  });

  testWidgets('SkeletonList shimmers otherwise', (tester) async {
    await _pump(tester, const SkeletonList(label: 'Loading'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('MatchRow shows pen, grade and toggles the lock', (tester) async {
    bool? locked;
    await _pump(
      tester,
      MatchRow(
        index: '2',
        photoColors: const [Color(0xFF88AACC)],
        pencilColor: const Color(0xFF1959A6),
        code: '140',
        name: 'Ultramarine',
        grade: MatchGrade.close,
        deltaE: 7.6,
        percent: 22,
        locked: false,
        onLockChanged: (v) => locked = v,
        semanticLabel: 'Colour 2, matched to 140 Ultramarine',
      ),
    );
    expect(find.text('140'), findsOneWidget);
    expect(find.text('Ultramarine'), findsOneWidget);
    expect(find.text('22%'), findsOneWidget);
    expect(find.text('CLOSE'), findsOneWidget);
    await tester.tap(find.byTooltip('Lock colour'));
    expect(locked, isTrue);
    expect(
      tester.getSize(find.byType(MatchRow)).height,
      greaterThanOrEqualTo(58),
    );
  });

  testWidgets('MatchRow draws a visible box for every photo colour', (
    tester,
  ) async {
    const keys = [ValueKey('p0'), ValueKey('p1'), ValueKey('p2')];
    await _pump(
      tester,
      const MatchRow(
        index: '5',
        photoColors: [Color(0xFF884466), Color(0xFF994477), Color(0xFFAA5588)],
        photoKeys: keys,
        pencilColor: Color(0xFF7A3B6A),
        code: '099',
        name: 'Aubergine',
        grade: MatchGrade.close,
        deltaE: 6.2,
        locked: false,
        semanticLabel: 'Colour 5',
      ),
    );
    for (final k in keys) {
      final size = tester.getSize(find.byKey(k));
      expect(size.width, greaterThan(0));
      expect(size.height, greaterThan(0));
    }
  });

  testWidgets('HarmonySlotCard no-close says so in words', (tester) async {
    final h = tester.ensureSemantics();
    await _pump(
      tester,
      const SizedBox(
        width: 120,
        child: HarmonySlotCard(
          role: '+180°',
          color: Color(0xFF777777),
          code: '071',
          name: 'Bordeaux red',
          deltaE: 22.8,
          noClose: true,
        ),
      ),
    );
    expect(find.text('No close pencil'), findsOneWidget);
    expect(find.text('nearest 071 at 22.8'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '+180°, no close pencil, nearest 071 Bordeaux red at 22.8',
      ),
      findsOneWidget,
    );
    h.dispose();
  });

  testWidgets('ControlsSection dims with a reason', (tester) async {
    await _pump(
      tester,
      const ControlsSection(
        title: 'Colours',
        disabledReason: 'Unlock or remove a colour first',
        child: Text('slider'),
      ),
    );
    expect(find.text('COLOURS'), findsOneWidget);
    expect(find.text('Unlock or remove a colour first'), findsOneWidget);
    expect(find.byType(Opacity), findsOneWidget);
  });
}
