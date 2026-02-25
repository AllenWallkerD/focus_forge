import 'dart:ui';

class SpriteConfig {
  final int spriteWidth;
  final int spriteHeight;
  final List<Offset> windowOffsets;
  final Offset? chimneyOffset;
  final Offset? pondOffset;
  final Offset? starOffset;

  const SpriteConfig({
    required this.spriteWidth,
    required this.spriteHeight,
    this.windowOffsets = const [],
    this.chimneyOffset,
    this.pondOffset,
    this.starOffset,
  });

  static const configs = <String, SpriteConfig>{
    'cottage': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 48,
      windowOffsets: [Offset(9, 28)],
    ),
    'house': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 48,
      windowOffsets: [Offset(8, 26), Offset(22, 26)],
    ),
    'shop': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 48,
      windowOffsets: [Offset(11, 35)],
    ),
    'bakery': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 48,
      windowOffsets: [Offset(9, 28)],
      chimneyOffset: Offset(24, 5),
    ),
    'park': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 48,
      pondOffset: Offset(14, 36),
    ),
    'library': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 48,
      windowOffsets: [Offset(9, 32), Offset(22, 32)],
    ),
    'factory': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 48,
      windowOffsets: [Offset(8, 26), Offset(14, 26), Offset(20, 26)],
      chimneyOffset: Offset(7, 2),
    ),
    'tower': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 64,
      windowOffsets: [
        Offset(11, 24), Offset(19, 24),
        Offset(11, 31), Offset(19, 31),
        Offset(11, 38), Offset(19, 38),
      ],
    ),
    'temple': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 64,
      windowOffsets: [Offset(9, 40), Offset(22, 40)],
      starOffset: Offset(15, 5),
    ),
    'castle': SpriteConfig(
      spriteWidth: 32,
      spriteHeight: 64,
      windowOffsets: [
        Offset(4, 25), Offset(26, 25),
        Offset(11, 33), Offset(19, 33),
      ],
      starOffset: Offset(15, 8),
    ),
  };

  static SpriteConfig getConfig(String type) =>
      configs[type] ?? configs['cottage']!;
}
