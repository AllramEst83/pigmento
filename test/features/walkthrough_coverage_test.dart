import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/export/pdf_page_size.dart';
import 'package:pigmento/core/extraction/extractor.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart';
import 'package:pigmento/core/wheel/wheel_layout.dart';
import 'package:pigmento/features/export/export_sheet.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/extract/extract_controls.dart';
import 'package:pigmento/features/settings/settings_screen.dart';
import 'package:pigmento/features/swatches/swatches_screen.dart';
import 'package:pigmento/features/walkthrough/walkthrough_content.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';
import 'package:pigmento/ui/adaptive_scaffold.dart';

/// Which walkthrough section documents the controls in each source folder
/// or file.
const _sectionOfSource = {
  'lib/features/onboarding/': WalkthroughIds.start,
  'lib/ui/adaptive_scaffold.dart': WalkthroughIds.start,
  'lib/features/wheel/': WalkthroughIds.wheel,
  'lib/features/extract/': WalkthroughIds.extract,
  'lib/features/swatches/': WalkthroughIds.swatches,
  'lib/features/export/': WalkthroughIds.swatches,
  'lib/features/pencils/': WalkthroughIds.pencils,
  'lib/features/shopping/': WalkthroughIds.pencils,
  'lib/features/settings/': WalkthroughIds.settings,
};

/// Literal on-screen strings that are not controls (headings, prompts,
/// messages, dialog chrome), or controls every user knows (Cancel).
const _notControls = {
  'Which pencils do you have?',
  'Measure your own pencils for truer colours.',
  'Choose a pencil',
  'Cancel',
  'Save', // dialog buttons; the Extract Save is documented
  'Undo', // snackbar action; each Undo is documented with its action
  'View', // snackbar action that opens a just-saved swatch
  'Swatch', // default swatch name
  'Shopping list', // shopping screen title; the cart button is documented
  'Settings', // settings screen title
  'Ticks as the wheel turns',
  'How every screen and control works',
  'Greyscale with L* on each pencil',
  'Photo in value bands, each with a pencil',
  'Tap a neutral grey or white spot',
  'Photo cleared',
  'e.g. for shadows',
  'Rename swatch', // dialog title; tapping the name is documented
  'Note', // dialog title
  'No other pencils were matched',
  'No pencils to match',
  'No values to study',
  'Could not build the list',
  'Match a photo to your pencils', // Extract empty state
};

/// Starts of multi-line explanatory texts (empty states), not controls.
const _notControlPrefixes = [
  'Could not',
  'Pencils you do not own that match',
  'Save the colours of a photo',
];

/// Literal labels of buttons, chips, segments, menu items, list tiles and
/// tooltips in [source]. Interpolated strings are skipped.
Iterable<String> _controlLabels(String source) sync* {
  final patterns = [
    RegExp(r"tooltip:\s*'([^'$]+)'"),
    RegExp(r"(?:label|title|child):\s*(?:const\s+)?Text\(\s*'([^'$]+)'"),
    RegExp(r"Text\(\s*'([^'$]+)'"),
  ];
  for (final p in patterns) {
    for (final m in p.allMatches(source)) {
      yield m.group(1)!.replaceAll(r"\'", "'");
    }
  }
}

String _norm(String s) => s.toLowerCase().replaceAll('’', "'");

void main() {
  test('every walkthrough section has an id, intro and items', () {
    final ids = walkthroughSections.map((s) => s.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, [
      WalkthroughIds.start,
      WalkthroughIds.wheel,
      WalkthroughIds.extract,
      WalkthroughIds.swatches,
      WalkthroughIds.pencils,
      WalkthroughIds.settings,
    ]);
    for (final s in walkthroughSections) {
      expect(s.intro, isNotEmpty);
      expect(s.items, isNotEmpty);
    }
  });

  test('every shell tab opens an existing section', () {
    for (var i = 0; i < appDestinations.length; i++) {
      expect(walkthroughSection(walkthroughSectionOfBranch(i)), isNotNull);
    }
  });

  test('every literal control label in the app is explained in its '
      "screen's section", () {
    final missing = <String>[];
    final files = [
      ...Directory('lib/features')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      File('lib/ui/adaptive_scaffold.dart'),
    ];
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      final sectionId = _sectionOfSource.entries
          .where((e) => path.startsWith(e.key) || path == e.key)
          .map((e) => e.value)
          .firstOrNull;
      if (sectionId == null) continue; // walkthrough, debug
      final text = _norm(walkthroughSection(sectionId)!.allText);
      for (final label in _controlLabels(file.readAsStringSync())) {
        if (_notControls.contains(label)) continue;
        if (_notControlPrefixes.any(label.startsWith)) continue;
        if (!text.contains(_norm(label))) {
          missing.add('$sectionId: "$label" ($path)');
        }
      }
    }
    expect(missing, isEmpty, reason: 'Add these to walkthrough_content.dart');
  });

  test('every option of every chip row and segmented control is explained', () {
    String sectionText(String id) => _norm(walkthroughSection(id)!.allText);
    final expectations = <String, Iterable<String>>{
      WalkthroughIds.start: appDestinations.map((d) => d.label),
      WalkthroughIds.wheel: [
        ...WheelGrouping.values.map(groupingLabel),
        harmonyLabel(null),
        ...HarmonyType.values.map(harmonyLabel),
      ],
      WalkthroughIds.extract: [
        ...ExtractionMode.values.map(modeLabel),
        ...Mood.values.map(moodLabel),
        ...ExtractSort.values.map(sortLabel),
      ],
      WalkthroughIds.swatches: [
        ...SwatchFilter.values.map(filterLabel),
        ...ExportFormat.values.map((f) => f.label),
        ...ExportLabel.values.map(exportLabelText),
        ...PdfPageSize.values.map((p) => p.label),
      ],
      WalkthroughIds.settings: WheelModel.values.map(wheelModelLabel),
    };
    final missing = [
      for (final MapEntry(key: id, value: labels) in expectations.entries)
        for (final label in labels)
          if (!sectionText(id).contains(_norm(label))) '$id: "$label"',
    ];
    expect(missing, isEmpty, reason: 'Add these to walkthrough_content.dart');
  });
}
