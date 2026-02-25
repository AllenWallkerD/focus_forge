// Standalone Dart script — generates pixel-art PNG sprites for FocusForge city.
// Run: dart run tool/generate_sprites.dart
//
// Requires the `image` package (dev_dependency in pubspec.yaml).

import 'dart:io';
import 'package:image/image.dart' as img;

// ─── colour helpers ─────────────────────────────────────────────────────────

img.ColorRgba8 c(int r, int g, int b, [int a = 255]) =>
    img.ColorRgba8(r, g, b, a);

void px(img.Image im, int x, int y, img.ColorRgba8 col) {
  if (x >= 0 && x < im.width && y >= 0 && y < im.height) {
    im.setPixel(x, y, col);
  }
}

void rect(img.Image im, int x1, int y1, int x2, int y2, img.ColorRgba8 col) {
  for (int y = y1; y <= y2; y++) {
    for (int x = x1; x <= x2; x++) {
      px(im, x, y, col);
    }
  }
}

void hLine(img.Image im, int x1, int x2, int y, img.ColorRgba8 col) {
  for (int x = x1; x <= x2; x++) {
    px(im, x, y, col);
  }
}

void vLine(img.Image im, int x, int y1, int y2, img.ColorRgba8 col) {
  for (int y = y1; y <= y2; y++) {
    px(im, x, y, col);
  }
}

/// Draw a filled isometric diamond (for ground tiles).
void isoDiamond(img.Image im, int cx, int cy, int hw, int hh,
    img.ColorRgba8 fill, img.ColorRgba8 outline) {
  // hw = half-width, hh = half-height
  for (int dy = -hh; dy <= hh; dy++) {
    final span = (hw * (hh - dy.abs()) / hh).round();
    for (int dx = -span; dx <= span; dx++) {
      px(im, cx + dx, cy + dy, fill);
    }
  }
  // outline edges
  for (int dy = -hh; dy <= hh; dy++) {
    final span = (hw * (hh - dy.abs()) / hh).round();
    px(im, cx - span, cy + dy, outline);
    px(im, cx + span, cy + dy, outline);
  }
}

/// Filled triangle pointing up.
void triUp(img.Image im, int cx, int topY, int halfBase, int height,
    img.ColorRgba8 col) {
  for (int row = 0; row < height; row++) {
    final span = (halfBase * row / (height - 1)).round();
    hLine(im, cx - span, cx + span, topY + row, col);
  }
}

// ─── save helper ────────────────────────────────────────────────────────────

void save(img.Image im, String path) {
  File(path).writeAsBytesSync(img.encodePng(im));
  print('  wrote $path (${im.width}x${im.height})');
}

img.Image blank(int w, int h) =>
    img.Image(width: w, height: h, numChannels: 4);

// ─── ground tiles ───────────────────────────────────────────────────────────

void generateGrassTiles() {
  const w = 32, h = 16;

  void makeGrass(String name, img.ColorRgba8 base, img.ColorRgba8 accent,
      img.ColorRgba8 outline, int seed) {
    final im = blank(w, h);
    isoDiamond(im, 15, 7, 15, 7, base, outline);
    // Speckle detail
    final rng = seed;
    for (int i = 0; i < 8; i++) {
      final sx = 5 + ((rng * (i + 3) * 7) % 22);
      final sy = 3 + ((rng * (i + 1) * 13) % 10);
      px(im, sx, sy, accent);
    }
    save(im, 'assets/sprites/tiles/$name');
  }

  // Light mode
  makeGrass('grass_1.png', c(139, 195, 74), c(124, 179, 66), c(85, 139, 47), 1);
  makeGrass('grass_2.png', c(129, 199, 132), c(102, 187, 106), c(56, 142, 60), 2);
  makeGrass('grass_3.png', c(156, 204, 101), c(139, 195, 74), c(104, 159, 56), 3);

  // Dark mode
  makeGrass('grass_dark_1.png', c(26, 46, 26), c(33, 58, 33), c(18, 35, 18), 4);
  makeGrass('grass_dark_2.png', c(30, 52, 30), c(38, 62, 38), c(20, 38, 20), 5);
  makeGrass('grass_dark_3.png', c(24, 42, 28), c(30, 54, 34), c(16, 32, 20), 6);
}

// ─── buildings (32x48 or 32x64) ─────────────────────────────────────────────

void generateCottage() {
  final im = blank(32, 48);
  final outline = c(80, 60, 40);
  final wall = c(210, 180, 140);     // tan
  final wallDark = c(185, 155, 115);
  final roof = c(139, 90, 43);       // brown
  final roofDark = c(110, 70, 30);
  final window = c(100, 181, 246);
  final door = c(93, 64, 55);

  // Shadow
  rect(im, 6, 42, 26, 44, c(0, 0, 0, 40));

  // Left wall
  rect(im, 4, 22, 15, 42, wallDark);
  // Right wall
  rect(im, 16, 22, 27, 42, wall);
  // Outline walls
  vLine(im, 4, 22, 42, outline);
  vLine(im, 27, 22, 42, outline);
  hLine(im, 4, 27, 42, outline);

  // Roof (triangle)
  triUp(im, 15, 10, 15, 13, roof);
  // Roof right highlight
  for (int row = 0; row < 12; row++) {
    final span = (15 * row / 12).round();
    for (int dx = 1; dx <= span; dx++) {
      px(im, 16 + dx, 11 + row, roofDark);
    }
  }
  // Roof outline
  for (int row = 0; row < 13; row++) {
    final span = (15 * row / 12).round();
    px(im, 15 - span, 10 + row, outline);
    px(im, 15 + span, 10 + row, outline);
  }
  hLine(im, 0, 31, 22, outline);

  // Window
  rect(im, 7, 26, 12, 30, window);
  rect(im, 7, 26, 12, 26, outline);
  rect(im, 7, 30, 12, 30, outline);
  vLine(im, 7, 26, 30, outline);
  vLine(im, 12, 26, 30, outline);
  vLine(im, 9, 26, 30, outline); // crossbar

  // Door
  rect(im, 19, 33, 24, 42, door);
  vLine(im, 19, 33, 42, outline);
  vLine(im, 24, 33, 42, outline);
  hLine(im, 19, 24, 33, outline);
  px(im, 23, 38, c(255, 215, 0)); // doorknob

  save(im, 'assets/sprites/buildings/cottage.png');
}

void generateHouse() {
  final im = blank(32, 48);
  final outline = c(40, 70, 40);
  final wall = c(165, 214, 167);     // sage green
  final wallDark = c(129, 199, 132);
  final roof = c(56, 100, 56);       // dark green
  final window = c(100, 181, 246);
  final door = c(121, 85, 72);

  rect(im, 6, 42, 26, 44, c(0, 0, 0, 40));

  // Walls
  rect(im, 3, 20, 15, 42, wallDark);
  rect(im, 16, 20, 28, 42, wall);
  vLine(im, 3, 20, 42, outline);
  vLine(im, 28, 20, 42, outline);
  hLine(im, 3, 28, 42, outline);

  // Roof
  triUp(im, 15, 8, 16, 13, roof);
  hLine(im, 0, 31, 20, outline);
  for (int row = 0; row < 13; row++) {
    final span = (16 * row / 12).round();
    px(im, 15 - span, 8 + row, outline);
    px(im, 15 + span, 8 + row, outline);
  }

  // Windows (two)
  rect(im, 6, 24, 11, 28, window);
  vLine(im, 6, 24, 28, outline);
  vLine(im, 11, 24, 28, outline);
  hLine(im, 6, 11, 24, outline);
  hLine(im, 6, 11, 28, outline);

  rect(im, 20, 24, 25, 28, window);
  vLine(im, 20, 24, 28, outline);
  vLine(im, 25, 24, 28, outline);
  hLine(im, 20, 25, 24, outline);
  hLine(im, 20, 25, 28, outline);

  // Door
  rect(im, 13, 33, 18, 42, door);
  vLine(im, 13, 33, 42, outline);
  vLine(im, 18, 33, 42, outline);
  hLine(im, 13, 18, 33, outline);
  px(im, 17, 38, c(255, 215, 0));

  save(im, 'assets/sprites/buildings/house.png');
}

void generateShop() {
  final im = blank(32, 48);
  final outline = c(30, 50, 80);
  final wall = c(100, 149, 237);     // blue
  final wallDark = c(80, 129, 217);
  final roof = c(158, 158, 158);     // grey
  final awning = c(255, 112, 67);    // orange
  final window = c(227, 242, 253);
  final door = c(93, 64, 55);

  rect(im, 6, 42, 26, 44, c(0, 0, 0, 40));

  // Walls
  rect(im, 3, 18, 15, 42, wallDark);
  rect(im, 16, 18, 28, 42, wall);
  vLine(im, 3, 18, 42, outline);
  vLine(im, 28, 18, 42, outline);
  hLine(im, 3, 28, 42, outline);

  // Flat roof
  rect(im, 2, 15, 29, 18, roof);
  hLine(im, 2, 29, 15, outline);
  hLine(im, 2, 29, 18, outline);
  vLine(im, 2, 15, 18, outline);
  vLine(im, 29, 15, 18, outline);

  // Awning
  rect(im, 3, 28, 28, 31, awning);
  // Awning stripes
  for (int x = 3; x <= 28; x += 4) {
    vLine(im, x, 28, 31, c(230, 90, 50));
  }
  hLine(im, 3, 28, 28, outline);
  hLine(im, 3, 28, 31, outline);

  // Large shop window
  rect(im, 6, 32, 17, 38, window);
  vLine(im, 6, 32, 38, outline);
  vLine(im, 17, 32, 38, outline);
  hLine(im, 6, 17, 32, outline);
  hLine(im, 6, 17, 38, outline);
  vLine(im, 11, 32, 38, outline); // divider

  // Door
  rect(im, 21, 34, 25, 42, door);
  vLine(im, 21, 34, 42, outline);
  vLine(im, 25, 34, 42, outline);
  hLine(im, 21, 25, 34, outline);
  px(im, 24, 38, c(255, 215, 0));

  // Sign above awning
  rect(im, 8, 20, 23, 26, c(255, 255, 255));
  hLine(im, 8, 23, 20, outline);
  hLine(im, 8, 23, 26, outline);
  vLine(im, 8, 20, 26, outline);
  vLine(im, 23, 20, 26, outline);

  save(im, 'assets/sprites/buildings/shop.png');
}

void generateBakery() {
  final im = blank(32, 48);
  final outline = c(100, 60, 20);
  final wall = c(255, 183, 77);      // warm orange
  final wallDark = c(230, 160, 55);
  final roof = c(139, 90, 43);       // brown
  final window = c(255, 241, 118);   // warm glow
  final door = c(121, 85, 72);
  final chimney = c(120, 80, 50);

  rect(im, 6, 42, 26, 44, c(0, 0, 0, 40));

  // Walls
  rect(im, 4, 22, 15, 42, wallDark);
  rect(im, 16, 22, 27, 42, wall);
  vLine(im, 4, 22, 42, outline);
  vLine(im, 27, 22, 42, outline);
  hLine(im, 4, 27, 42, outline);

  // Roof
  triUp(im, 15, 12, 14, 11, roof);
  hLine(im, 1, 30, 22, outline);
  for (int row = 0; row < 11; row++) {
    final span = (14 * row / 10).round();
    px(im, 15 - span, 12 + row, outline);
    px(im, 15 + span, 12 + row, outline);
  }

  // Chimney
  rect(im, 22, 5, 26, 16, chimney);
  vLine(im, 22, 5, 16, outline);
  vLine(im, 26, 5, 16, outline);
  hLine(im, 22, 26, 5, outline);
  // Chimney top bricks
  hLine(im, 21, 27, 5, c(100, 65, 35));
  hLine(im, 21, 27, 6, c(100, 65, 35));

  // Window (warm glow)
  rect(im, 7, 26, 12, 30, window);
  vLine(im, 7, 26, 30, outline);
  vLine(im, 12, 26, 30, outline);
  hLine(im, 7, 12, 26, outline);
  hLine(im, 7, 12, 30, outline);
  vLine(im, 9, 26, 30, outline);
  hLine(im, 7, 12, 28, outline);

  // Door
  rect(im, 19, 33, 24, 42, door);
  vLine(im, 19, 33, 42, outline);
  vLine(im, 24, 33, 42, outline);
  hLine(im, 19, 24, 33, outline);
  px(im, 23, 38, c(255, 215, 0));

  // Bread sign (small rect above door)
  rect(im, 19, 28, 24, 31, c(210, 180, 140));
  hLine(im, 19, 24, 28, outline);
  hLine(im, 19, 24, 31, outline);

  save(im, 'assets/sprites/buildings/bakery.png');
}

void generatePark() {
  final im = blank(32, 48);
  final outline = c(46, 100, 46);
  final grass = c(102, 187, 106);
  final treeGreen = c(76, 175, 80);
  final treeDark = c(56, 142, 60);
  final trunk = c(121, 85, 72);
  final pond = c(66, 165, 245);
  final pondDark = c(33, 150, 243);

  // Ground (isometric diamond)
  isoDiamond(im, 15, 35, 14, 8, grass, outline);

  // Left tree
  rect(im, 7, 24, 8, 30, trunk);
  triUp(im, 7, 14, 6, 11, treeDark);
  triUp(im, 7, 11, 5, 8, treeGreen);

  // Right tree
  rect(im, 22, 26, 23, 30, trunk);
  triUp(im, 22, 17, 5, 10, treeDark);
  triUp(im, 22, 14, 4, 7, treeGreen);

  // Pond (oval shape)
  for (int dy = -3; dy <= 3; dy++) {
    final span = (5 * (3 - dy.abs()) / 3).round() + 1;
    hLine(im, 14 - span, 14 + span, 36 + dy, pond);
  }
  // Pond outline
  for (int dy = -3; dy <= 3; dy++) {
    final span = (5 * (3 - dy.abs()) / 3).round() + 1;
    px(im, 14 - span, 36 + dy, pondDark);
    px(im, 14 + span, 36 + dy, pondDark);
  }
  // Highlight on pond
  px(im, 13, 34, c(144, 202, 249));
  px(im, 14, 34, c(144, 202, 249));

  // Small flowers
  px(im, 5, 34, c(244, 143, 177));
  px(im, 25, 32, c(255, 213, 79));
  px(im, 10, 38, c(186, 104, 200));

  save(im, 'assets/sprites/buildings/park.png');
}

void generateLibrary() {
  final im = blank(32, 48);
  final outline = c(60, 30, 80);
  final wall = c(171, 130, 200);     // purple
  final wallDark = c(149, 110, 180);
  final roof = c(100, 60, 130);
  final window = c(187, 222, 251);
  final door = c(93, 64, 55);

  rect(im, 6, 42, 26, 44, c(0, 0, 0, 40));

  // Walls
  rect(im, 4, 22, 15, 42, wallDark);
  rect(im, 16, 22, 27, 42, wall);
  vLine(im, 4, 22, 42, outline);
  vLine(im, 27, 22, 42, outline);
  hLine(im, 4, 27, 42, outline);

  // Pointed roof
  triUp(im, 15, 6, 15, 17, roof);
  hLine(im, 0, 31, 22, outline);
  for (int row = 0; row < 17; row++) {
    final span = (15 * row / 16).round();
    px(im, 15 - span, 6 + row, outline);
    px(im, 15 + span, 6 + row, outline);
  }

  // Tall windows (arched)
  for (int wx in [7, 20]) {
    rect(im, wx, 26, wx + 4, 38, window);
    // Arch top
    px(im, wx + 1, 25, window);
    px(im, wx + 2, 24, window);
    px(im, wx + 3, 25, window);
    // Outline
    vLine(im, wx, 26, 38, outline);
    vLine(im, wx + 4, 26, 38, outline);
    hLine(im, wx, wx + 4, 38, outline);
    px(im, wx, 25, outline);
    px(im, wx + 1, 24, outline);
    px(im, wx + 2, 23, outline);
    px(im, wx + 3, 24, outline);
    px(im, wx + 4, 25, outline);
    // Cross bar
    hLine(im, wx, wx + 4, 32, outline);
  }

  // Door
  rect(im, 13, 35, 18, 42, door);
  vLine(im, 13, 35, 42, outline);
  vLine(im, 18, 35, 42, outline);
  hLine(im, 13, 18, 35, outline);

  // Book symbol on door
  px(im, 15, 37, c(255, 255, 255));
  px(im, 16, 37, c(255, 255, 255));
  px(im, 15, 38, c(255, 255, 255));
  px(im, 16, 38, c(255, 255, 255));

  save(im, 'assets/sprites/buildings/library.png');
}

void generateFactory() {
  final im = blank(32, 48);
  final outline = c(55, 71, 79);
  final wall = c(144, 164, 174);     // grey
  final wallDark = c(120, 144, 156);
  final roof = c(96, 125, 139);
  final window = c(187, 222, 251);
  final chimney = c(84, 110, 122);

  rect(im, 6, 42, 26, 44, c(0, 0, 0, 40));

  // Walls
  rect(im, 3, 20, 15, 42, wallDark);
  rect(im, 16, 20, 28, 42, wall);
  vLine(im, 3, 20, 42, outline);
  vLine(im, 28, 20, 42, outline);
  hLine(im, 3, 28, 42, outline);

  // Flat roof
  rect(im, 2, 17, 29, 20, roof);
  hLine(im, 2, 29, 17, outline);
  hLine(im, 2, 29, 20, outline);

  // Tall chimney
  rect(im, 5, 2, 10, 17, chimney);
  vLine(im, 5, 2, 17, outline);
  vLine(im, 10, 2, 17, outline);
  hLine(im, 5, 10, 2, outline);
  // Chimney cap
  rect(im, 4, 2, 11, 4, c(69, 90, 100));
  hLine(im, 4, 11, 2, outline);
  hLine(im, 4, 11, 4, outline);

  // Windows (industrial — small row)
  for (int wx in [6, 12, 18, 24]) {
    rect(im, wx, 24, wx + 3, 28, window);
    vLine(im, wx, 24, 28, outline);
    vLine(im, wx + 3, 24, 28, outline);
    hLine(im, wx, wx + 3, 24, outline);
    hLine(im, wx, wx + 3, 28, outline);
  }

  // Loading dock door
  rect(im, 12, 34, 20, 42, c(80, 80, 80));
  vLine(im, 12, 34, 42, outline);
  vLine(im, 20, 34, 42, outline);
  hLine(im, 12, 20, 34, outline);
  // Door ridges
  hLine(im, 13, 19, 36, c(70, 70, 70));
  hLine(im, 13, 19, 38, c(70, 70, 70));
  hLine(im, 13, 19, 40, c(70, 70, 70));

  save(im, 'assets/sprites/buildings/factory.png');
}

void generateTower() {
  final im = blank(32, 64);
  final outline = c(40, 53, 80);
  final wall = c(130, 155, 195);     // blue-steel
  final wallDark = c(110, 135, 175);
  final roof = c(80, 100, 140);
  final window = c(187, 222, 251);
  final antenna = c(100, 100, 100);

  rect(im, 8, 58, 24, 60, c(0, 0, 0, 40));

  // Walls (narrow and tall)
  rect(im, 8, 18, 15, 58, wallDark);
  rect(im, 16, 18, 23, 58, wall);
  vLine(im, 8, 18, 58, outline);
  vLine(im, 23, 18, 58, outline);
  hLine(im, 8, 23, 58, outline);

  // Flat roof
  rect(im, 6, 15, 25, 18, roof);
  hLine(im, 6, 25, 15, outline);
  hLine(im, 6, 25, 18, outline);
  vLine(im, 6, 15, 18, outline);
  vLine(im, 25, 15, 18, outline);

  // Antenna
  vLine(im, 15, 3, 15, antenna);
  vLine(im, 16, 3, 15, antenna);
  // Antenna tip
  px(im, 15, 2, c(255, 0, 0));
  px(im, 16, 2, c(255, 0, 0));
  // Antenna crossbars
  hLine(im, 13, 18, 8, antenna);
  hLine(im, 14, 17, 12, antenna);

  // Windows (multi-floor)
  for (int floor = 0; floor < 5; floor++) {
    final wy = 22 + floor * 7;
    // Left window
    rect(im, 10, wy, 13, wy + 4, window);
    vLine(im, 10, wy, wy + 4, outline);
    vLine(im, 13, wy, wy + 4, outline);
    hLine(im, 10, 13, wy, outline);
    hLine(im, 10, 13, wy + 4, outline);
    // Right window
    rect(im, 18, wy, 21, wy + 4, window);
    vLine(im, 18, wy, wy + 4, outline);
    vLine(im, 21, wy, wy + 4, outline);
    hLine(im, 18, 21, wy, outline);
    hLine(im, 18, 21, wy + 4, outline);
  }

  // Floor lines
  for (int floor = 1; floor < 5; floor++) {
    final fy = 18 + floor * 7 + 4;
    hLine(im, 8, 23, fy, c(90, 115, 155));
  }

  // Entry
  rect(im, 13, 52, 18, 58, c(70, 70, 70));
  vLine(im, 13, 52, 58, outline);
  vLine(im, 18, 52, 58, outline);
  hLine(im, 13, 18, 52, outline);

  save(im, 'assets/sprites/buildings/tower.png');
}

void generateTemple() {
  final im = blank(32, 64);
  final outline = c(120, 90, 20);
  final wall = c(255, 236, 179);     // gold/cream
  final wallDark = c(230, 210, 150);
  final roof = c(180, 140, 50);
  final roofDark = c(150, 110, 30);
  final window = c(255, 241, 118);
  final star = c(255, 215, 0);

  rect(im, 6, 58, 26, 60, c(0, 0, 0, 40));

  // Walls
  rect(im, 4, 28, 15, 58, wallDark);
  rect(im, 16, 28, 27, 58, wall);
  vLine(im, 4, 28, 58, outline);
  vLine(im, 27, 28, 58, outline);
  hLine(im, 4, 27, 58, outline);

  // Ornate roof (layered)
  // Bottom tier
  rect(im, 2, 24, 29, 28, roof);
  hLine(im, 2, 29, 24, outline);
  hLine(im, 2, 29, 28, outline);

  // Middle tier
  triUp(im, 15, 10, 13, 15, roofDark);
  for (int row = 0; row < 15; row++) {
    final span = (13 * row / 14).round();
    px(im, 15 - span, 10 + row, outline);
    px(im, 15 + span, 10 + row, outline);
  }

  // Roof ridge details
  for (int i = 0; i < 5; i++) {
    px(im, 3 + i * 6, 25, c(200, 160, 60));
    px(im, 3 + i * 6, 26, c(200, 160, 60));
  }

  // Star on top
  px(im, 15, 5, star);
  px(im, 14, 6, star);
  px(im, 15, 6, star);
  px(im, 16, 6, star);
  px(im, 15, 7, star);
  px(im, 13, 6, star);
  px(im, 17, 6, star);
  px(im, 15, 4, star);

  // Tall windows with arches
  for (int wx in [7, 20]) {
    rect(im, wx, 34, wx + 4, 48, window);
    px(im, wx + 1, 33, window);
    px(im, wx + 2, 32, window);
    px(im, wx + 3, 33, window);
    vLine(im, wx, 34, 48, outline);
    vLine(im, wx + 4, 34, 48, outline);
    hLine(im, wx, wx + 4, 48, outline);
    px(im, wx, 33, outline);
    px(im, wx + 1, 32, outline);
    px(im, wx + 2, 31, outline);
    px(im, wx + 3, 32, outline);
    px(im, wx + 4, 33, outline);
  }

  // Entrance (wide arch)
  rect(im, 12, 50, 19, 58, c(120, 90, 40));
  vLine(im, 12, 50, 58, outline);
  vLine(im, 19, 50, 58, outline);
  hLine(im, 12, 19, 50, outline);
  px(im, 13, 49, outline);
  px(im, 18, 49, outline);

  // Columns
  vLine(im, 5, 28, 58, c(200, 170, 100));
  vLine(im, 6, 28, 58, c(200, 170, 100));
  vLine(im, 25, 28, 58, c(200, 170, 100));
  vLine(im, 26, 28, 58, c(200, 170, 100));

  save(im, 'assets/sprites/buildings/temple.png');
}

void generateCastle() {
  final im = blank(32, 64);
  final outline = c(50, 30, 70);
  final wall = c(156, 120, 190);     // purple
  final wallDark = c(136, 100, 170);
  final roof = c(100, 70, 130);
  final window = c(187, 222, 251);
  final gate = c(80, 60, 50);
  final star = c(255, 215, 0);

  rect(im, 4, 58, 28, 60, c(0, 0, 0, 40));

  // Main walls
  rect(im, 6, 24, 15, 58, wallDark);
  rect(im, 16, 24, 25, 58, wall);
  vLine(im, 6, 24, 58, outline);
  vLine(im, 25, 24, 58, outline);
  hLine(im, 6, 25, 58, outline);

  // Left tower
  rect(im, 1, 16, 8, 58, wallDark);
  vLine(im, 1, 16, 58, outline);
  vLine(im, 8, 16, 24, outline);
  hLine(im, 1, 8, 58, outline);

  // Right tower
  rect(im, 23, 16, 30, 58, wall);
  vLine(im, 23, 16, 24, outline);
  vLine(im, 30, 16, 58, outline);
  hLine(im, 23, 30, 58, outline);

  // Crenellations (left tower)
  for (int i = 0; i < 3; i++) {
    final bx = 1 + i * 3;
    rect(im, bx, 13, bx + 1, 16, wallDark);
    vLine(im, bx, 13, 16, outline);
    vLine(im, bx + 1, 13, 16, outline);
    hLine(im, bx, bx + 1, 13, outline);
  }

  // Crenellations (right tower)
  for (int i = 0; i < 3; i++) {
    final bx = 23 + i * 3;
    rect(im, bx, 13, bx + 1, 16, wall);
    vLine(im, bx, 13, 16, outline);
    vLine(im, bx + 1, 13, 16, outline);
    hLine(im, bx, bx + 1, 13, outline);
  }

  // Center crenellations
  for (int i = 0; i < 4; i++) {
    final bx = 8 + i * 4;
    rect(im, bx, 21, bx + 2, 24, roof);
    vLine(im, bx, 21, 24, outline);
    vLine(im, bx + 2, 21, 24, outline);
    hLine(im, bx, bx + 2, 21, outline);
  }
  hLine(im, 6, 25, 24, outline);

  // Tower windows
  rect(im, 3, 22, 6, 28, window);
  vLine(im, 3, 22, 28, outline);
  vLine(im, 6, 22, 28, outline);
  hLine(im, 3, 6, 22, outline);
  hLine(im, 3, 6, 28, outline);

  rect(im, 25, 22, 28, 28, window);
  vLine(im, 25, 22, 28, outline);
  vLine(im, 28, 22, 28, outline);
  hLine(im, 25, 28, 22, outline);
  hLine(im, 25, 28, 28, outline);

  // Center windows
  rect(im, 10, 30, 13, 36, window);
  vLine(im, 10, 30, 36, outline);
  vLine(im, 13, 30, 36, outline);
  hLine(im, 10, 13, 30, outline);
  hLine(im, 10, 13, 36, outline);

  rect(im, 18, 30, 21, 36, window);
  vLine(im, 18, 30, 36, outline);
  vLine(im, 21, 30, 36, outline);
  hLine(im, 18, 21, 30, outline);
  hLine(im, 18, 21, 36, outline);

  // Gate
  rect(im, 12, 46, 19, 58, gate);
  vLine(im, 12, 46, 58, outline);
  vLine(im, 19, 46, 58, outline);
  hLine(im, 12, 19, 46, outline);
  // Arch
  px(im, 13, 45, gate);
  px(im, 14, 44, gate);
  px(im, 15, 44, gate);
  px(im, 16, 44, gate);
  px(im, 17, 44, gate);
  px(im, 18, 45, gate);
  px(im, 13, 45, outline);
  px(im, 14, 44, outline);
  px(im, 17, 44, outline);
  px(im, 18, 45, outline);

  // Gate portcullis
  for (int gy = 47; gy <= 57; gy += 2) {
    hLine(im, 13, 18, gy, c(100, 80, 70));
  }

  // Star
  px(im, 15, 8, star);
  px(im, 16, 8, star);
  px(im, 14, 9, star);
  px(im, 15, 9, star);
  px(im, 16, 9, star);
  px(im, 17, 9, star);
  px(im, 15, 10, star);
  px(im, 16, 10, star);
  px(im, 15, 7, star);
  px(im, 16, 7, star);

  save(im, 'assets/sprites/buildings/castle.png');
}

// ─── infrastructure tiles ────────────────────────────────────────────────────

void generateCobbleTiles() {
  const w = 32, h = 16;

  void makeCobble(String name, img.ColorRgba8 base, img.ColorRgba8 line,
      img.ColorRgba8 outline, int seed) {
    final im = blank(w, h);
    isoDiamond(im, 15, 7, 15, 7, base, outline);
    // Brick-line pattern across the diamond
    for (int row = 2; row < 14; row += 3) {
      final hh = 7;
      final dy = row - hh;
      final span = (15 * (hh - dy.abs()) / hh).round();
      for (int dx = -span + 1; dx < span; dx += 1) {
        px(im, 15 + dx, row, line);
      }
    }
    // Vertical joints (offset each row)
    for (int row = 1; row < 14; row++) {
      final hh = 7;
      final dy = row - hh;
      final span = (15 * (hh - dy.abs()) / hh).round();
      final offset = (row ~/ 3).isEven ? 0 : 3;
      for (int dx = -span + 2 + offset; dx < span; dx += 6) {
        px(im, 15 + dx, row, line);
      }
    }
    // Speckle variation
    for (int i = 0; i < 6; i++) {
      final sx = 6 + ((seed * (i + 3) * 7) % 20);
      final sy = 3 + ((seed * (i + 1) * 11) % 10);
      px(im, sx, sy, line);
    }
    save(im, 'assets/sprites/tiles/$name');
  }

  // Light
  makeCobble('cobble_1.png', c(168, 152, 136), c(140, 125, 110),
      c(120, 105, 90), 1);
  makeCobble('cobble_2.png', c(175, 160, 145), c(145, 130, 115),
      c(125, 110, 95), 2);
  // Dark
  makeCobble('cobble_dark_1.png', c(58, 52, 46), c(45, 40, 35),
      c(35, 30, 25), 3);
  makeCobble('cobble_dark_2.png', c(62, 56, 50), c(48, 43, 38),
      c(38, 33, 28), 4);
}

void generateSidewalkTiles() {
  const w = 32, h = 16;

  void makeSidewalk(String name, img.ColorRgba8 grass, img.ColorRgba8 stone,
      img.ColorRgba8 outline) {
    final im = blank(w, h);
    // Fill with grass first
    isoDiamond(im, 15, 7, 15, 7, grass, outline);
    // Stone border strip along edges (inner ring ~2px from edge)
    for (int dy = -7; dy <= 7; dy++) {
      final span = (15 * (7 - dy.abs()) / 7).round();
      final innerSpan = span - 2;
      if (innerSpan < 0) continue;
      // Left edge strip
      for (int dx = -span; dx <= -innerSpan; dx++) {
        px(im, 15 + dx, 7 + dy, stone);
      }
      // Right edge strip
      for (int dx = innerSpan; dx <= span; dx++) {
        px(im, 15 + dx, 7 + dy, stone);
      }
    }
    save(im, 'assets/sprites/tiles/$name');
  }

  // Light
  makeSidewalk('sidewalk_1.png', c(139, 195, 74), c(180, 170, 155),
      c(85, 139, 47));
  // Dark
  makeSidewalk('sidewalk_dark_1.png', c(26, 46, 26), c(55, 50, 45),
      c(18, 35, 18));
}

void generateInfraSprites() {
  // ── Lamp post (10x20) ──
  {
    final im = blank(10, 20);
    final iron = c(60, 60, 65);
    final ironDark = c(45, 45, 50);
    final glow = c(255, 220, 130);
    final glowDim = c(255, 200, 80, 180);

    // Post
    vLine(im, 5, 6, 19, iron);
    vLine(im, 4, 6, 19, ironDark);
    // Base
    hLine(im, 3, 6, 19, iron);
    hLine(im, 3, 6, 18, ironDark);
    // Top crossbar
    hLine(im, 1, 8, 6, iron);
    // Left lantern
    rect(im, 0, 2, 3, 5, ironDark);
    px(im, 1, 3, glow);
    px(im, 2, 3, glow);
    px(im, 1, 4, glowDim);
    px(im, 2, 4, glowDim);
    // Right lantern
    rect(im, 6, 2, 9, 5, ironDark);
    px(im, 7, 3, glow);
    px(im, 8, 3, glow);
    px(im, 7, 4, glowDim);
    px(im, 8, 4, glowDim);
    // Lantern tops
    hLine(im, 0, 3, 2, iron);
    hLine(im, 6, 9, 2, iron);
    // Top ornament
    px(im, 4, 1, iron);
    px(im, 5, 1, iron);
    px(im, 4, 0, ironDark);
    px(im, 5, 0, ironDark);

    save(im, 'assets/sprites/infrastructure/lamp_post.png');
  }

  // ── Bench (14x8) ──
  {
    final im = blank(14, 8);
    final wood = c(160, 110, 60);
    final woodDark = c(130, 85, 40);
    final ironLeg = c(70, 70, 75);

    // Seat planks
    hLine(im, 2, 11, 3, wood);
    hLine(im, 2, 11, 4, woodDark);
    hLine(im, 2, 11, 5, wood);
    // Back rest
    hLine(im, 2, 11, 1, wood);
    hLine(im, 2, 11, 2, woodDark);
    // Iron legs
    vLine(im, 2, 5, 7, ironLeg);
    vLine(im, 3, 5, 7, ironLeg);
    vLine(im, 10, 5, 7, ironLeg);
    vLine(im, 11, 5, 7, ironLeg);
    // Arm rests
    px(im, 1, 2, ironLeg);
    px(im, 1, 3, ironLeg);
    px(im, 12, 2, ironLeg);
    px(im, 12, 3, ironLeg);

    save(im, 'assets/sprites/infrastructure/bench.png');
  }

  // ── Fence post (8x14) ──
  {
    final im = blank(8, 14);
    final wood = c(140, 100, 55);
    final woodDark = c(115, 80, 40);
    final woodLight = c(165, 125, 75);

    // Main post
    rect(im, 3, 0, 4, 13, wood);
    vLine(im, 3, 0, 13, woodDark);
    vLine(im, 4, 0, 13, woodLight);
    // Pointed top
    px(im, 3, 0, woodLight);
    px(im, 4, 0, woodLight);
    // Horizontal rails (for drawing between posts, just show stubs)
    hLine(im, 0, 7, 4, wood);
    hLine(im, 0, 7, 5, woodDark);
    hLine(im, 0, 7, 9, wood);
    hLine(im, 0, 7, 10, woodDark);

    save(im, 'assets/sprites/infrastructure/fence_post.png');
  }
}

// ─── decorations ────────────────────────────────────────────────────────────

void generateTree() {
  final im = blank(16, 24);
  final trunk = c(121, 85, 72);
  final outline = c(56, 80, 40);
  final green1 = c(76, 175, 80);
  final green2 = c(56, 142, 60);
  final green3 = c(46, 125, 50);

  // Trunk
  rect(im, 7, 16, 8, 22, trunk);
  vLine(im, 6, 16, 22, c(100, 70, 55));
  vLine(im, 9, 16, 22, c(100, 70, 55));

  // Canopy layers
  triUp(im, 7, 10, 6, 8, green3);
  triUp(im, 7, 6, 5, 7, green2);
  triUp(im, 7, 2, 4, 6, green1);

  // Outline
  for (int row = 0; row < 8; row++) {
    final span = (6 * row / 7).round();
    px(im, 7 - span, 10 + row, outline);
    px(im, 7 + span, 10 + row, outline);
  }

  save(im, 'assets/sprites/decorations/tree.png');
}

void generateBush() {
  final im = blank(16, 12);
  final green = c(85, 139, 47);
  final greenLight = c(104, 159, 56);

  // Main bush body (oval-ish)
  for (int dy = -3; dy <= 3; dy++) {
    final span = (6 * (3 - dy.abs()) / 3).round() + 1;
    hLine(im, 7 - span, 7 + span, 6 + dy, green);
  }
  // Highlight
  for (int dy = -2; dy <= 0; dy++) {
    final span = (4 * (2 - dy.abs()) / 2).round();
    hLine(im, 6 - span, 6 + span, 5 + dy, greenLight);
  }

  save(im, 'assets/sprites/decorations/bush.png');
}

void generateGrassTuft() {
  final im = blank(8, 8);
  final green = c(102, 187, 106);
  final greenDark = c(76, 175, 80);

  // Three blades of grass
  px(im, 2, 5, greenDark);
  px(im, 2, 4, green);
  px(im, 1, 3, green);

  px(im, 4, 5, greenDark);
  px(im, 4, 4, green);
  px(im, 4, 3, green);
  px(im, 4, 2, green);

  px(im, 6, 5, greenDark);
  px(im, 6, 4, green);
  px(im, 7, 3, green);

  save(im, 'assets/sprites/decorations/grass_tuft.png');
}

// ─── citizens (4x8 pixel-art, 3 variants) ──────────────────────────────────

void generateCitizens() {
  // Variant 1: Blue shirt citizen
  {
    final im = blank(4, 8);
    // Head (skin)
    px(im, 1, 0, c(240, 200, 160));
    px(im, 2, 0, c(240, 200, 160));
    px(im, 1, 1, c(230, 190, 150));
    px(im, 2, 1, c(230, 190, 150));
    // Body (blue shirt)
    px(im, 0, 2, c(66, 133, 244));
    px(im, 1, 2, c(66, 133, 244));
    px(im, 2, 2, c(66, 133, 244));
    px(im, 3, 2, c(66, 133, 244));
    px(im, 1, 3, c(55, 120, 230));
    px(im, 2, 3, c(55, 120, 230));
    // Legs (dark pants)
    px(im, 1, 4, c(60, 60, 70));
    px(im, 2, 4, c(60, 60, 70));
    px(im, 1, 5, c(55, 55, 65));
    px(im, 2, 5, c(55, 55, 65));
    // Feet
    px(im, 1, 6, c(80, 50, 30));
    px(im, 2, 6, c(80, 50, 30));
    save(im, 'assets/sprites/citizens/citizen_1.png');
  }

  // Variant 2: Red shirt citizen
  {
    final im = blank(4, 8);
    // Head (darker skin)
    px(im, 1, 0, c(200, 160, 120));
    px(im, 2, 0, c(200, 160, 120));
    px(im, 1, 1, c(190, 150, 110));
    px(im, 2, 1, c(190, 150, 110));
    // Body (red shirt)
    px(im, 0, 2, c(219, 68, 55));
    px(im, 1, 2, c(219, 68, 55));
    px(im, 2, 2, c(219, 68, 55));
    px(im, 3, 2, c(219, 68, 55));
    px(im, 1, 3, c(200, 55, 45));
    px(im, 2, 3, c(200, 55, 45));
    // Legs (brown pants)
    px(im, 1, 4, c(100, 75, 50));
    px(im, 2, 4, c(100, 75, 50));
    px(im, 1, 5, c(90, 65, 40));
    px(im, 2, 5, c(90, 65, 40));
    // Feet
    px(im, 1, 6, c(50, 50, 55));
    px(im, 2, 6, c(50, 50, 55));
    save(im, 'assets/sprites/citizens/citizen_2.png');
  }

  // Variant 3: Green shirt citizen
  {
    final im = blank(4, 8);
    // Head (light skin)
    px(im, 1, 0, c(255, 220, 185));
    px(im, 2, 0, c(255, 220, 185));
    px(im, 1, 1, c(245, 210, 175));
    px(im, 2, 1, c(245, 210, 175));
    // Body (green shirt)
    px(im, 0, 2, c(76, 175, 80));
    px(im, 1, 2, c(76, 175, 80));
    px(im, 2, 2, c(76, 175, 80));
    px(im, 3, 2, c(76, 175, 80));
    px(im, 1, 3, c(60, 155, 65));
    px(im, 2, 3, c(60, 155, 65));
    // Legs (grey pants)
    px(im, 1, 4, c(80, 80, 90));
    px(im, 2, 4, c(80, 80, 90));
    px(im, 1, 5, c(70, 70, 80));
    px(im, 2, 5, c(70, 70, 80));
    // Feet
    px(im, 1, 6, c(90, 60, 35));
    px(im, 2, 6, c(90, 60, 35));
    save(im, 'assets/sprites/citizens/citizen_3.png');
  }
}

// ─── main ───────────────────────────────────────────────────────────────────

void main() {
  print('Generating pixel-art sprites for FocusForge...\n');

  print('Ground tiles:');
  generateGrassTiles();

  print('\nCobblestone & sidewalk tiles:');
  generateCobbleTiles();
  generateSidewalkTiles();

  print('\nBuildings:');
  generateCottage();
  generateHouse();
  generateShop();
  generateBakery();
  generatePark();
  generateLibrary();
  generateFactory();
  generateTower();
  generateTemple();
  generateCastle();

  print('\nDecorations:');
  generateTree();
  generateBush();
  generateGrassTuft();

  print('\nInfrastructure:');
  generateInfraSprites();

  print('\nCitizens:');
  generateCitizens();

  print('\nDone! Generated 31 sprite files.');
}
