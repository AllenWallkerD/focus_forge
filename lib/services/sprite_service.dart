import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/app_logger.dart';

class SpriteSheet {
  final Map<String, ui.Image> buildings;
  final Map<String, ui.Image> tiles;
  final Map<String, ui.Image> decorations;
  final Map<String, ui.Image> infrastructure;
  final Map<String, ui.Image> citizens;

  const SpriteSheet({
    required this.buildings,
    required this.tiles,
    required this.decorations,
    required this.infrastructure,
    this.citizens = const {},
  });

  ui.Image? building(String type) => buildings[type];
  ui.Image? tile(String name) => tiles[name];
  ui.Image? decoration(String name) => decorations[name];
  ui.Image? infra(String name) => infrastructure[name];
  ui.Image? citizen(String name) => citizens[name];

  void dispose() {
    for (final img in buildings.values) {
      img.dispose();
    }
    for (final img in tiles.values) {
      img.dispose();
    }
    for (final img in decorations.values) {
      img.dispose();
    }
    for (final img in infrastructure.values) {
      img.dispose();
    }
    for (final img in citizens.values) {
      img.dispose();
    }
  }
}

class SpriteService {
  SpriteSheet? _sheet;
  bool _initialized = false;

  bool get isLoaded => _initialized;
  SpriteSheet get sheet => _sheet!;

  Future<void> initialize() async {
    if (_initialized) return;

    final buildingNames = [
      'cottage', 'house', 'shop', 'bakery', 'park',
      'library', 'factory', 'tower', 'temple', 'castle',
    ];

    final tileNames = [
      'grass_1', 'grass_2', 'grass_3',
      'grass_dark_1', 'grass_dark_2', 'grass_dark_3',
      'cobble_1', 'cobble_2',
      'cobble_dark_1', 'cobble_dark_2',
      'sidewalk_1', 'sidewalk_dark_1',
    ];

    final decorationNames = ['tree', 'bush', 'grass_tuft'];

    final infraNames = ['lamp_post', 'bench', 'fence_post'];

    final citizenNames = ['citizen_1', 'citizen_2', 'citizen_3'];

    final futures = <String, Future<ui.Image>>{};

    for (final name in buildingNames) {
      futures['b:$name'] = _loadImage('assets/sprites/buildings/$name.png');
    }
    for (final name in tileNames) {
      futures['t:$name'] = _loadImage('assets/sprites/tiles/$name.png');
    }
    for (final name in decorationNames) {
      futures['d:$name'] = _loadImage('assets/sprites/decorations/$name.png');
    }
    for (final name in infraNames) {
      futures['i:$name'] = _loadImage('assets/sprites/infrastructure/$name.png');
    }
    for (final name in citizenNames) {
      futures['c:$name'] = _loadImage('assets/sprites/citizens/$name.png');
    }

    final results = <String, ui.Image>{};
    await Future.wait(
      futures.entries.map((entry) async {
        try {
          results[entry.key] = await entry.value;
        } catch (e) {
          AppLogger.warning('Sprite load failed: ${entry.key}', e);
        }
      }),
    );

    final buildings = <String, ui.Image>{};
    final tiles = <String, ui.Image>{};
    final decorations = <String, ui.Image>{};
    final infrastructure = <String, ui.Image>{};
    final citizenSprites = <String, ui.Image>{};

    for (final entry in results.entries) {
      final key = entry.key;
      final name = key.substring(2);
      if (key.startsWith('b:')) {
        buildings[name] = entry.value;
      } else if (key.startsWith('t:')) {
        tiles[name] = entry.value;
      } else if (key.startsWith('i:')) {
        infrastructure[name] = entry.value;
      } else if (key.startsWith('c:')) {
        citizenSprites[name] = entry.value;
      } else {
        decorations[name] = entry.value;
      }
    }

    _sheet = SpriteSheet(
      buildings: buildings,
      tiles: tiles,
      decorations: decorations,
      infrastructure: infrastructure,
      citizens: citizenSprites,
    );
    _initialized = true;
  }

  Future<ui.Image> _loadImage(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  void dispose() {
    _sheet?.dispose();
    _sheet = null;
    _initialized = false;
  }
}

final spriteServiceProvider = Provider<SpriteService>((ref) {
  final service = SpriteService();
  ref.onDispose(() => service.dispose());
  return service;
});
