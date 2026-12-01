import 'package:material_ui/material_ui.dart';

/// One control (or gesture) and what it does.
class WalkthroughItem {
  const WalkthroughItem(this.control, this.what);

  /// The control's name as it appears on screen.
  final String control;

  /// What it does, in a sentence or two.
  final String what;
}

/// The walkthrough of one screen.
class WalkthroughSection {
  const WalkthroughSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.intro,
    required this.items,
  });

  /// Stable id, used to open the walkthrough at this section.
  final String id;
  final String title;
  final IconData icon;
  final String intro;
  final List<WalkthroughItem> items;

  /// All of this section's text, for search and coverage checks.
  String get allText => [
    title,
    intro,
    for (final i in items) '${i.control} ${i.what}',
  ].join('\n');
}

/// Section ids.
abstract final class WalkthroughIds {
  static const start = 'start';
  static const wheel = 'wheel';
  static const extract = 'extract';
  static const swatches = 'swatches';
  static const pencils = 'pencils';
  static const settings = 'settings';
}

/// The whole walkthrough, one section per screen, in app order.
const List<WalkthroughSection> walkthroughSections = [
  WalkthroughSection(
    id: WalkthroughIds.start,
    title: 'Getting started',
    icon: Icons.flag_outlined,
    intro:
        'Pigmento turns photos and colour ideas into the coloured pencils you '
        'actually own. Set up your pencils once, then move between the four '
        'main screens.',
    items: [
      WalkthroughItem(
        'Set up your pencils',
        'The first time you open the app, pick your colour system and tap '
            'Next, then pick the box you own and tap Finish. You can change '
            'both later in Settings.',
      ),
      WalkthroughItem(
        'Calibration — coming later',
        'A future step for measuring your own pencils. It does nothing yet.',
      ),
      WalkthroughItem(
        'Wheel, Extract, Swatches, My pencils',
        'The navigation bar (a side rail on tablets) switches between the '
            'main screens. Tapping the screen you are on takes it back to '
            'its start.',
      ),
      WalkthroughItem(
        'Wheel model',
        'On the Wheel, the Model RYB or Model OKLCH badge shows which colour '
            'wheel is in use; tap it to change it in Settings.',
      ),
      WalkthroughItem(
        'Help',
        'The question-mark button opens this walkthrough at the screen you '
            'are on.',
      ),
      WalkthroughItem(
        'Settings',
        'The gear button opens Settings. See the Settings section below.',
      ),
    ],
  ),
  WalkthroughSection(
    id: WalkthroughIds.wheel,
    title: 'Wheel',
    icon: Icons.palette_outlined,
    intro:
        'Your pencils on a colour wheel. The pencil under the pointer at the '
        'top is selected and shown in the centre with its code, name, hex '
        'and lightness (L*). Greys and browns sit on a fixed inner ring of '
        'arcs, dark to light; they have no hue, so they do not turn.',
    items: [
      WalkthroughItem(
        'Spin the wheel',
        'Drag to turn it. It glides, then snaps to the nearest pencil, with '
            'a tick for each pencil that passes (turn ticks off with Haptics '
            'in Settings).',
      ),
      WalkthroughItem(
        'Tap a pencil',
        'Turns that pencil to the pointer. Tapping a neutral on the inner '
            'ring selects it.',
      ),
      WalkthroughItem(
        'Press and hold a pencil',
        'Adds it to the picks tray at the bottom, to save a hand-picked set.',
      ),
      WalkthroughItem(
        'Previous pencil / Next pencil',
        'The arrow buttons beside the wheel step one pencil at a time. On a '
            'keyboard, the arrow keys do the same, Page Up and Page Down jump '
            'by hue family and Home goes to the lowest pen number.',
      ),
      WalkthroughItem(
        'Hue family, Warm/cool, By box, Pen order, Owned/missing',
        'Groupings for the wheel. By box shows a row of boxes and highlights '
            'what each box holds, so you can see what a bigger box would '
            'add. Owned/missing appears when Show all is on in My pencils.',
      ),
      WalkthroughItem(
        'None, Complementary, Analogous, Split, Triadic, Tetradic, Square, '
            'Mono',
        'Harmonies. The shape drawn on the wheel turns with the selected '
            'pencil and lands on the owned pencils closest to each harmony '
            'colour. None hides it.',
      ),
      WalkthroughItem(
        'Spread and Steps',
        'Sliders under the harmonies: Spread sets how far Analogous reaches '
            'each side (15–45°); Steps sets how many Mono shades (3–5).',
      ),
      WalkthroughItem(
        'Harmony cards',
        'Under the wheel, one card per harmony colour: its role (BASE, '
            '+180°…), the pencil and how far it is from the ideal colour. '
            '"No close pencil" means none of yours is near. Tap a card to '
            'turn that pencil to the pointer; press and hold to add it to '
            'the picks.',
      ),
      WalkthroughItem(
        'Hue rings / Value rings',
        'Hue rings place pencils by colourfulness (chroma); Value rings place '
            'them by lightness, which helps when planning lights and darks.',
      ),
      WalkthroughItem(
        'Save harmony',
        'Saves the harmony shown as a swatch in your Swatches library.',
      ),
      WalkthroughItem(
        'Picks tray and Save as swatch',
        'Pencils you pressed and held collect here. Tap a pick’s cross to '
            'remove it; Save as swatch saves them all as one swatch.',
      ),
    ],
  ),
  WalkthroughSection(
    id: WalkthroughIds.extract,
    title: 'Extract',
    icon: Icons.colorize_outlined,
    intro:
        'Turn a photo into a palette of your own pencils. Each colour found '
        'in the photo is matched to the closest pencil you own.',
    items: [
      WalkthroughItem(
        'Camera / Gallery',
        'Take or choose a photo, then crop it. On the crop screen, the '
            'aspect ratios along the bottom fix the crop’s shape; the '
            'selected one is highlighted. Backing out of the crop keeps the '
            'whole photo.',
      ),
      WalkthroughItem(
        'The photo and its markers',
        'Numbered markers show where each colour sits in the photo; the '
            'numbers match the list of matches below (a strip of cards on '
            'wide screens).',
      ),
      WalkthroughItem(
        'Open settings / Choose from gallery',
        'If Android blocked the camera or your photos, Open settings lets '
            'you allow it again; Choose from gallery picks a photo another '
            'way.',
      ),
      WalkthroughItem(
        'The controls sheet',
        'On a phone the controls sit in a sheet at the bottom. Its top line '
            'sums up the colour count, mode and mood; tap it or drag it up to '
            'open the controls, drag it down to tuck them away. Value check '
            'and Value study also sit as chips over the list.',
      ),
      WalkthroughItem(
        'Tap the photo',
        'Adds that spot as a colour of its own, locked so it stays.',
      ),
      WalkthroughItem(
        'Press and hold the photo (magnifier)',
        'Shows a magnifier with a crosshair above your finger. Drag to aim: '
            'the box at the centre marks the pixels picked and the ring shows '
            'the exact colour you will get. Let go to add it, or let go off '
            'the photo to cancel.',
      ),
      WalkthroughItem(
        'Swatch strip',
        'Each card shows the photo colour on top and your pencil below, with '
            'its code, name and how close the match is: Great, Close or Far.',
      ),
      WalkthroughItem(
        'Lock colour / Unlock colour',
        'The padlock on a card keeps that colour when the photo is extracted '
            'again or the count changes.',
      ),
      WalkthroughItem(
        'Tap a swatch card: Choose a pencil, Harmony',
        'Shows the closest pencils with their difference (ΔE) to swap in, '
            'lock or unlock the colour, and Harmony, which opens that pencil '
            'on the wheel.',
      ),
      WalkthroughItem(
        'next best',
        'When two photo colours land on the same pencil, this button uses the '
            'next best pencil for one of them.',
      ),
      WalkthroughItem(
        'Save',
        'Saves the strip as a photo swatch, with a thumbnail of the photo.',
      ),
      WalkthroughItem(
        'Clear photo',
        'Empties the Extract screen so you can start fresh. Undo in the '
            'message brings it back; saved swatches are never affected.',
      ),
      WalkthroughItem(
        'Controls',
        'Opens the extraction controls (a side panel on tablets). Close the '
            'sheet by tapping above it or swiping it down.',
      ),
      WalkthroughItem(
        'Colour count',
        'The slider sets how many colours to find, from 3 to 12.',
      ),
      WalkthroughItem(
        'Mode: Dominant / Distinct',
        'Dominant favours the largest areas. Distinct spreads the colours '
            'across hues so small accents survive.',
      ),
      WalkthroughItem(
        'Mood: Original, Pastel, Muted, Vivid, Dark',
        'Shifts the photo’s colours before matching. The result is still '
            'pencils you own.',
      ),
      WalkthroughItem(
        'Sort: Prominence, Lightness, Hue, Pen number',
        'Orders the swatch strip.',
      ),
      WalkthroughItem(
        'Value check',
        'Shows the photo and swatches in greyscale with each pencil’s '
            'lightness (L*), to check lights and darks.',
      ),
      WalkthroughItem(
        'Value study',
        'Splits the photo into 3, 4 or 5 value bands (the band buttons), '
            'each mapped to a pencil. Save is off while the study shows.',
      ),
      WalkthroughItem(
        'Neutral spot / Reset white balance',
        'Neutral spot asks you to tap (or press and hold to aim at) a grey or '
            'white area; the colours are corrected so it reads neutral. '
            'Cancel in the banner stops; Reset white balance undoes it.',
      ),
    ],
  ),
  WalkthroughSection(
    id: WalkthroughIds.swatches,
    title: 'Swatches',
    icon: Icons.grid_view_outlined,
    intro:
        'Your saved palettes. A swatch keeps its pencils even if your '
        'collection changes.',
    items: [
      WalkthroughItem(
        'Search name, code or pencil / Clear search',
        'Finds swatches by name, pencil code or pencil name.',
      ),
      WalkthroughItem(
        'All, Photo, Harmony, Picks, Not owned',
        'Filters by where a swatch came from. Not owned shows swatches that '
            'use pencils you no longer have.',
      ),
      WalkthroughItem(
        'Open a swatch',
        'Tap a card. With no swatches yet, the Extract and Wheel buttons '
            'take you to where swatches are made.',
      ),
      WalkthroughItem(
        'Rename swatch',
        'Tap the swatch’s name at the top to rename it.',
      ),
      WalkthroughItem(
        'Tap a pencil / Swap pencil',
        'Choose another of the closest pencils for that colour.',
      ),
      WalkthroughItem(
        'Actions for a pencil: Add note / Edit note, Move up, Move down, '
            'Delete',
        'The menu on each row. A Note is a short reminder, e.g. for shadows. '
            'Drag the handle at the end of a row to reorder.',
      ),
      WalkthroughItem(
        'Re-match to my pencils',
        'When a swatch uses pencils you no longer own, swaps them for your '
            'closest owned pencils. Undo puts them back.',
      ),
      WalkthroughItem('Duplicate', 'Makes a copy of the swatch.'),
      WalkthroughItem(
        'Delete swatch',
        'Deletes it. Undo in the message brings it back.',
      ),
      WalkthroughItem(
        'Export: Card, Strip, CSV, JSON, PDF, ASE, GPL',
        'Card and Strip are images, CSV and JSON are data, PDF is a printable '
            'sheet, ASE and GPL are palettes for Adobe apps and GIMP.',
      ),
      WalkthroughItem(
        'Export options: Horizontal / Vertical, A4 / A5, Number, Name, HEX, '
            'RGB, L*',
        'Horizontal or Vertical lays out a strip; A4 or A5 sets the PDF page; '
            'the label chips choose what is printed under each pencil.',
      ),
      WalkthroughItem(
        'Save to gallery / Share',
        'Save to gallery stores an image export in your photos; Share sends '
            'the file to another app.',
      ),
    ],
  ),
  WalkthroughSection(
    id: WalkthroughIds.pencils,
    title: 'My pencils',
    icon: Icons.edit_outlined,
    intro:
        'The pencils you own: your box plus any singles you bought, less any '
        'you lost. Every match in the app uses this list.',
    items: [
      WalkthroughItem(
        'Owned count and grid',
        'Shows how many of the range you own, with every owned pencil in '
            'pen-number order.',
      ),
      WalkthroughItem(
        'Show all',
        'Shows the whole range, with the pencils you do not own marked '
            'missing.',
      ),
      WalkthroughItem(
        'Owned, Missing, Single, Lost, Measured',
        'Each tile says how you have it. Missing pencils are a dashed '
            'outline; Single (plus badge) is one you bought loose; Lost '
            '(slashed badge) is a box pencil you no longer have; Measured '
            '(diamond) uses your own measured colour.',
      ),
      WalkthroughItem(
        'Tap a pencil / I own this',
        'Opens the pencil’s details. I own this adds a single you bought or '
            'removes one you lost.',
      ),
      WalkthroughItem(
        'Shopping list',
        'The cart button lists pencils you do not own that would clearly '
            'improve your current matches.',
      ),
      WalkthroughItem(
        'Mark owned',
        'After buying a pencil from the shopping list, adds it to your '
            'collection and matches again. Undo takes it back out.',
      ),
    ],
  ),
  WalkthroughSection(
    id: WalkthroughIds.settings,
    title: 'Settings',
    icon: Icons.settings_outlined,
    intro: 'Choices that apply across the whole app.',
    items: [
      WalkthroughItem(
        'Colour system',
        'The pencil range you use. Each range keeps its own collection.',
      ),
      WalkthroughItem(
        'Box',
        'The box you own. Changing it updates every screen at once.',
      ),
      WalkthroughItem(
        'Wheel model',
        "Painter's RYB (red opposite green, as in painting) or Perceptual "
            'OKLCH. It changes the wheel and which colours harmonies pair.',
      ),
      WalkthroughItem(
        'Haptics',
        'Ticks as the wheel turns. Switch off for a silent wheel.',
      ),
      WalkthroughItem(
        'Theme',
        'System follows your phone; Dark (the default) or Light keep one '
            'look. The pencil colours and exports never change with it.',
      ),
      WalkthroughItem(
        'Walkthrough',
        'Opens this guide. It also opens once by itself after setup.',
      ),
      WalkthroughItem(
        'Debug: colour match',
        'A developer tool that matches any hex colour to a pencil.',
      ),
      WalkthroughItem(
        'Version',
        'The app version and build number. Mention it when you report a '
            'problem.',
      ),
    ],
  ),
];

/// The section with [id], or null.
WalkthroughSection? walkthroughSection(String? id) {
  for (final s in walkthroughSections) {
    if (s.id == id) return s;
  }
  return null;
}
