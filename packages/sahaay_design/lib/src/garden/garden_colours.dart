import 'package:flutter/painting.dart';

/// The garden's colours: a marigold afternoon. The garden, and Today's
/// button into it, are the only places in Sahaay with colour; every other
/// screen stays on its warm paper (docs/design-system.md, The garden).
abstract final class GardenColours {
  static const skyTop = Color(0xFFFFD9B0);
  static const skyBottom = Color(0xFFFFF3DF);
  static const sun = Color(0xFFFFB43C);
  static const halo = Color(0xFFFFD58A);
  static const cloud = Color(0xFFFFF8EE);
  static const hillFar = Color(0xFFC9C98E);
  static const hillNear = Color(0xFFA7B46E);
  static const tree = Color(0xFF7E9A4C);
  static const trunk = Color(0xFF7A5236);
  static const lawnTop = Color(0xFFB7C77A);
  static const lawnBottom = Color(0xFF93AE5A);
  static const tuft = Color(0xFF748E3E);
  static const soil = Color(0xFF6B4128);
  static const soilDark = Color(0xFF4F2E1C);
  static const stone = Color(0xFFE8D8C0);
  static const wood = Color(0xFFE6C89A);
  static const woodShade = Color(0xFFB98F62);

  /// Outlines of everything drawn.
  static const ink = Color(0xFF3D2618);
  static const stem = Color(0xFF5E8B3A);
  static const leaf = Color(0xFF8DB253);
  static const bud = Color(0xFFA9C468);
  static const centre = Color(0xFF7A3B12);

  /// Marigold, hibiscus and bougainvillea; each day's flower takes one.
  static const petals = [
    Color(0xFFF7A21B),
    Color(0xFFE4572E),
    Color(0xFFD6336C),
    Color(0xFFFFC93C),
    Color(0xFFF2711C),
    Color(0xFFB5179E),
  ];

  /// The garden button's petal outlines: the same flowers, deeper, so a
  /// thin line still reads bright on paper.
  static const buttonPetals = [
    Color(0xFFE8590C),
    Color(0xFFD62839),
    Color(0xFFC2185B),
    Color(0xFFF59F00),
    Color(0xFF9C27B0),
  ];

  /// Titles on the garden.
  static const text = Color(0xFF3A2414);

  /// Quieter text on the guide's cards.
  static const soft = Color(0xFF7A5A44);

  /// The guide's cards.
  static const sheet = Color(0xFFFFF8EE);

  /// The gardens of earlier months: a scrapbook of doodled flowers in soft,
  /// calm colours, more of them than anywhere else in Sahaay.
  static const blush = Color(0xFFF6BFCB);
  static const rose = Color(0xFFEC8FA3);
  static const coral = Color(0xFFF4A08A);
  static const peach = Color(0xFFF8C9A0);
  static const butter = Color(0xFFF7DB7C);
  static const marigold = Color(0xFFF2B544);
  static const lavender = Color(0xFFBBA6E0);
  static const lilac = Color(0xFFDDBDEB);
  static const periwinkle = Color(0xFFA8B7EC);
  static const sky = Color(0xFFA9D6EC);
  static const mint = Color(0xFFB9E0C8);
  static const sage = Color(0xFFAFC497);
  static const cream = Color(0xFFFFFCF3);
  static const plum = Color(0xFF9C6B9E);

  /// A scrapbook flower's stem, and a doodle's.
  static const sprig = Color(0xFF7E9B63);
  static const doodleStem = Color(0xFF8FAF78);

  /// A sunflower's seeds.
  static const seeds = Color(0xFF9A6A3A);

  /// The scrapbook's pages, and their backs.
  static const page = Color(0xFFFFF6E6);
  static const pageBack = Color(0xFFF6EBD6);

  /// The terracotta thread round a bouquet's stems.
  static const thread = Color(0xFFC0604A);

  /// The colours a scrapbook flower's petals take.
  static const blooms = [
    blush,
    rose,
    coral,
    peach,
    butter,
    lavender,
    lilac,
    periwinkle,
    sky,
    plum,
  ];
}
