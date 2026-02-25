import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/constants/city_constants.dart';
import '../../../services/sprite_service.dart';
import '../domain/building_data.dart';
import '../domain/citizen_simulation.dart';
import '../domain/sprite_config.dart';

class CityPainter extends CustomPainter {
  final List<BuildingData> buildings;
  final int gridSize;
  final bool isDark;
  final String? selectedBuildingId;
  final double idleAnimation; // 0.0 – 1.0, loops continuously
  final Map<String, double> buildingScales; // pop-in scale per building ID
  final SpriteSheet sprites;
  final (int, int)? dragTarget;
  final bool isDragValid;
  final bool isEditMode;
  final List<Citizen> citizens;

  CityPainter({
    required this.buildings,
    required this.sprites,
    this.gridSize = CityConstants.gridSize,
    this.isDark = false,
    this.selectedBuildingId,
    this.idleAnimation = 0.0,
    this.buildingScales = const {},
    this.dragTarget,
    this.isDragValid = false,
    this.isEditMode = false,
    this.citizens = const [],
  });

  double get _sway => sin(idleAnimation * 2 * pi);

  // ── Pre-allocated paints to avoid GC pressure in paint() ────────────

  static final _spritePaint = Paint()..filterQuality = FilterQuality.none;

  static final _shadowPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.12);

  static final _darkTintPaint = Paint()
    ..color = const Color(0xFF0D1B2A).withValues(alpha: 0.35)
    ..blendMode = BlendMode.multiply;

  static final _darkTintLightPaint = Paint()
    ..color = const Color(0xFF0D1B2A).withValues(alpha: 0.3)
    ..blendMode = BlendMode.multiply;

  static final _darkCitizenTintPaint = Paint()
    ..color = const Color(0xFF0D1B2A).withValues(alpha: 0.2)
    ..blendMode = BlendMode.multiply;

  @override
  void paint(Canvas canvas, Size size) {
    final tileWidth = size.width / (gridSize + 1);
    final tileHeight = tileWidth * 0.5;

    final offsetX = size.width / 2;
    final offsetY = (size.height - gridSize * tileHeight) / 2;

    // ── Pre-computation (O(1) lookups) ────────────────────────────────

    final buildingMap = <(int, int), BuildingData>{};
    for (final b in buildings) {
      buildingMap[(b.gridX, b.gridY)] = b;
    }

    final roads = <(int, int), Set<int>>{};
    for (final pos in buildingMap.keys) {
      final (x, y) = pos;
      final dirs = <int>{};
      if (buildingMap.containsKey((x + 1, y))) dirs.add(0);
      if (buildingMap.containsKey((x, y + 1))) dirs.add(1);
      if (buildingMap.containsKey((x - 1, y))) dirs.add(2);
      if (buildingMap.containsKey((x, y - 1))) dirs.add(3);
      if (dirs.isNotEmpty) roads[pos] = dirs;
    }

    final perimeterEdges = <(int, int), Set<int>>{};
    for (final pos in buildingMap.keys) {
      final (x, y) = pos;
      final edges = <int>{};
      if (!buildingMap.containsKey((x + 1, y))) edges.add(0);
      if (!buildingMap.containsKey((x, y + 1))) edges.add(1);
      if (!buildingMap.containsKey((x - 1, y))) edges.add(2);
      if (!buildingMap.containsKey((x, y - 1))) edges.add(3);
      if (edges.isNotEmpty) perimeterEdges[pos] = edges;
    }

    // ── Grid border — subtle outline around the playable diamond ──────

    _drawGridBorder(canvas, tileWidth, tileHeight, offsetX, offsetY);

    // ── Main rendering loop (back-to-front scanline) ──────────────────

    for (int y = 0; y < gridSize; y++) {
      for (int x = 0; x < gridSize; x++) {
        final isoX = offsetX + (x - y) * tileWidth / 2;
        final isoY = offsetY + (x + y) * tileHeight / 2;
        final pos = (x, y);

        // 1. Ground tile
        final hasBuilding = buildingMap.containsKey(pos);
        final adjBuilding = _hasAdjacentBuilding(x, y, buildingMap);

        if (hasBuilding) {
          _drawCobbleTile(canvas, isoX, isoY, tileWidth, tileHeight, x, y);
        } else if (adjBuilding) {
          _drawSidewalkTile(
              canvas, isoX, isoY, tileWidth, tileHeight, x, y);
        } else {
          _drawGroundTile(canvas, isoX, isoY, tileWidth, tileHeight, x, y);
        }

        // 2. Road segments (+X and +Y only to avoid double-draw)
        final cellRoads = roads[pos];
        if (cellRoads != null) {
          if (cellRoads.contains(0)) {
            _drawRoadSegment(canvas, isoX, isoY, tileWidth, tileHeight, 0);
          }
          if (cellRoads.contains(1)) {
            _drawRoadSegment(canvas, isoX, isoY, tileWidth, tileHeight, 1);
          }
        }

        // 3. Infrastructure
        if (cellRoads != null && cellRoads.length >= 2) {
          _drawLampPost(canvas, isoX, isoY, tileWidth, tileHeight);
        } else if (cellRoads != null && cellRoads.length == 1) {
          final seed = x * 31 + y * 17;
          if (seed % 5 == 0) {
            _drawBench(canvas, isoX, isoY, tileWidth, tileHeight);
          }
        }

        // 4. Building or decoration
        final building = buildingMap[pos];
        if (building != null) {
          final isSelected = building.id == selectedBuildingId;
          final scale = buildingScales[building.id] ?? 1.0;

          if (scale < 0.01) continue;

          if (scale < 1.0) {
            canvas.save();
            final baseY = isoY + tileHeight * 0.3;
            canvas.translate(isoX, baseY);
            canvas.scale(scale, scale);
            canvas.translate(-isoX, -baseY);
          }

          _drawBuildingSprite(
            canvas, building, isoX, isoY, tileWidth, tileHeight, isSelected,
          );

          if (scale < 1.0) {
            canvas.restore();
          }
        } else if (!adjBuilding) {
          _drawDecorationSprite(
              canvas, isoX, isoY, tileWidth, tileHeight, x, y);
        }

        // 5. Citizens on this row (correct Z-order)
        for (final citizen in citizens) {
          final cy = citizen.gridY.round();
          final cx = citizen.gridX.round();
          if (cy == y && cx == x) {
            _drawCitizen(
                canvas, citizen, tileWidth, tileHeight, offsetX, offsetY);
          }
        }
      }
    }

    // ── Drag target highlight (edit mode) ─────────────────────────────

    if (isEditMode && dragTarget != null) {
      _drawDragTarget(canvas, tileWidth, tileHeight, offsetX, offsetY);
    }

    // ── Perimeter fence ───────────────────────────────────────────────

    _drawPerimeterFence(
      canvas, perimeterEdges, buildingMap, tileWidth, tileHeight,
      offsetX, offsetY,
    );
  }

  // ── Grid border ─────────────────────────────────────────────────────

  void _drawGridBorder(
    Canvas canvas,
    double tileW,
    double tileH,
    double offsetX,
    double offsetY,
  ) {
    // The four corner points of the 12×12 isometric diamond.
    final top = Offset(offsetX, offsetY);
    final right = Offset(
      offsetX + gridSize * tileW / 2,
      offsetY + gridSize * tileH / 2,
    );
    final bottom = Offset(
      offsetX,
      offsetY + gridSize * tileH,
    );
    final left = Offset(
      offsetX - gridSize * tileW / 2,
      offsetY + gridSize * tileH / 2,
    );

    final borderPath = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();

    canvas.drawPath(
      borderPath,
      Paint()
        ..color = (isDark ? const Color(0xFF4A6B3A) : const Color(0xFF7BA85E))
            .withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  // ── Ground tiles ────────────────────────────────────────────────────

  void _drawGroundTile(
    Canvas canvas, double x, double y, double w, double h, int gx, int gy,
  ) {
    final seed = (gx * 31 + gy * 17) % 3 + 1;
    final prefix = isDark ? 'grass_dark_' : 'grass_';
    final tile = sprites.tile('$prefix$seed');

    if (tile != null) {
      final src = Rect.fromLTWH(
          0, 0, tile.width.toDouble(), tile.height.toDouble());
      final dst = Rect.fromCenter(
          center: Offset(x, y + h / 2), width: w, height: h);
      canvas.drawImageRect(tile, src, dst, _spritePaint);
    } else {
      _drawFallbackTile(canvas, x, y, w, h);
    }
  }

  void _drawCobbleTile(
    Canvas canvas, double x, double y, double w, double h, int gx, int gy,
  ) {
    final seed = (gx * 31 + gy * 17) % 2 + 1;
    final prefix = isDark ? 'cobble_dark_' : 'cobble_';
    final tile = sprites.tile('$prefix$seed');

    if (tile != null) {
      final src = Rect.fromLTWH(
          0, 0, tile.width.toDouble(), tile.height.toDouble());
      final dst = Rect.fromCenter(
          center: Offset(x, y + h / 2), width: w, height: h);
      canvas.drawImageRect(tile, src, dst, _spritePaint);
    } else {
      final path = Path()
        ..moveTo(x, y)
        ..lineTo(x + w / 2, y + h / 2)
        ..lineTo(x, y + h)
        ..lineTo(x - w / 2, y + h / 2)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color =
              isDark ? const Color(0xFF3A3430) : const Color(0xFFA89888),
      );
    }
  }

  void _drawSidewalkTile(
    Canvas canvas, double x, double y, double w, double h, int gx, int gy,
  ) {
    final name = isDark ? 'sidewalk_dark_1' : 'sidewalk_1';
    final tile = sprites.tile(name);

    if (tile != null) {
      final src = Rect.fromLTWH(
          0, 0, tile.width.toDouble(), tile.height.toDouble());
      final dst = Rect.fromCenter(
          center: Offset(x, y + h / 2), width: w, height: h);
      canvas.drawImageRect(tile, src, dst, _spritePaint);
    } else {
      _drawGroundTile(canvas, x, y, w, h, gx, gy);
    }
  }

  void _drawFallbackTile(
      Canvas canvas, double x, double y, double w, double h) {
    final path = Path()
      ..moveTo(x, y)
      ..lineTo(x + w / 2, y + h / 2)
      ..lineTo(x, y + h)
      ..lineTo(x - w / 2, y + h / 2)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color =
            (isDark ? const Color(0xFF1A2E1A) : const Color(0xFF8BC34A))
                .withValues(alpha: 0.6),
    );
  }

  // ── Roads ───────────────────────────────────────────────────────────

  void _drawRoadSegment(
    Canvas canvas, double cx, double cy, double tileW, double tileH, int dir,
  ) {
    final centerY = cy + tileH / 2;
    final roadWidth = tileH * 0.15;

    final fillColor =
        isDark ? const Color(0xFF4A4540) : const Color(0xFFA09888);
    final edgeColor =
        isDark ? const Color(0xFF353230) : const Color(0xFF807060);

    double dx, dy;
    double perpX, perpY;

    if (dir == 0) {
      dx = tileW / 2;
      dy = tileH / 2;
      final len = sqrt(tileH * tileH / 4 + tileW * tileW / 4);
      perpX = -tileH / 2 / len * roadWidth;
      perpY = tileW / 2 / len * roadWidth;
    } else {
      dx = -tileW / 2;
      dy = tileH / 2;
      final len = sqrt(tileH * tileH / 4 + tileW * tileW / 4);
      perpX = -tileH / 2 / len * roadWidth;
      perpY = -tileW / 2 / len * roadWidth;
    }

    final path = Path()
      ..moveTo(cx + perpX, centerY + perpY)
      ..lineTo(cx + dx + perpX, centerY + dy + perpY)
      ..lineTo(cx + dx - perpX, centerY + dy - perpY)
      ..lineTo(cx - perpX, centerY - perpY)
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = edgeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );
  }

  // ── Infrastructure ──────────────────────────────────────────────────

  void _drawLampPost(
    Canvas canvas, double isoX, double isoY, double tileW, double tileH,
  ) {
    final sprite = sprites.infra('lamp_post');
    if (sprite != null) {
      final srcW = sprite.width.toDouble();
      final srcH = sprite.height.toDouble();
      final src = Rect.fromLTWH(0, 0, srcW, srcH);

      final destW = tileW * 0.18;
      final destH = destW * (srcH / srcW);
      final baseY = isoY + tileH * 0.3;
      final dst = Rect.fromLTWH(
        isoX + tileW * 0.15 - destW / 2,
        baseY - destH,
        destW,
        destH,
      );
      canvas.drawImageRect(sprite, src, dst, _spritePaint);
    }

    // Animated warm glow (solid circle, no blur)
    final glow = 0.15 + 0.1 * sin(idleAnimation * 2 * pi);
    canvas.drawCircle(
      Offset(isoX + tileW * 0.15, isoY - tileH * 0.1),
      tileW * 0.08,
      Paint()..color = Color.fromRGBO(255, 220, 130, glow),
    );
  }

  void _drawBench(
    Canvas canvas, double isoX, double isoY, double tileW, double tileH,
  ) {
    final sprite = sprites.infra('bench');
    if (sprite != null) {
      final srcW = sprite.width.toDouble();
      final srcH = sprite.height.toDouble();
      final src = Rect.fromLTWH(0, 0, srcW, srcH);

      final destW = tileW * 0.22;
      final destH = destW * (srcH / srcW);
      final baseY = isoY + tileH * 0.4;
      final dst = Rect.fromLTWH(
        isoX - tileW * 0.15 - destW / 2,
        baseY - destH,
        destW,
        destH,
      );
      canvas.drawImageRect(sprite, src, dst, _spritePaint);
    }
  }

  // ── Perimeter fence ─────────────────────────────────────────────────

  void _drawPerimeterFence(
    Canvas canvas,
    Map<(int, int), Set<int>> perimeterEdges,
    Map<(int, int), BuildingData> buildingMap,
    double tileW,
    double tileH,
    double offsetX,
    double offsetY,
  ) {
    if (perimeterEdges.isEmpty) return;

    final fenceSprite = sprites.infra('fence_post');
    final railPaint = Paint()
      ..color = isDark ? const Color(0xFF4A3E30) : const Color(0xFF8C6437)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final postPositions = <Offset>[];

    for (final entry in perimeterEdges.entries) {
      final (gx, gy) = entry.key;
      final edges = entry.value;
      final isoX = offsetX + (gx - gy) * tileW / 2;
      final isoY = offsetY + (gx + gy) * tileH / 2;
      final centerY = isoY + tileH / 2;

      for (final edge in edges) {
        Offset mid;
        switch (edge) {
          case 0:
            mid = Offset(isoX + tileW / 4, centerY + tileH / 4);
            break;
          case 1:
            mid = Offset(isoX - tileW / 4, centerY + tileH / 4);
            break;
          case 2:
            mid = Offset(isoX - tileW / 4, centerY - tileH / 4);
            break;
          case 3:
            mid = Offset(isoX + tileW / 4, centerY - tileH / 4);
            break;
          default:
            continue;
        }
        postPositions.add(mid);

        if (fenceSprite != null) {
          final srcW = fenceSprite.width.toDouble();
          final srcH = fenceSprite.height.toDouble();
          final src = Rect.fromLTWH(0, 0, srcW, srcH);
          final destW = tileW * 0.12;
          final destH = destW * (srcH / srcW);
          final dst = Rect.fromLTWH(
            mid.dx - destW / 2,
            mid.dy - destH * 0.7,
            destW,
            destH,
          );
          canvas.drawImageRect(fenceSprite, src, dst, _spritePaint);
        }
      }
    }

    // Connect adjacent fence posts with rails
    for (int i = 0; i < postPositions.length; i++) {
      for (int j = i + 1; j < postPositions.length; j++) {
        final dist = (postPositions[i] - postPositions[j]).distance;
        if (dist < tileW * 0.7 && dist > tileW * 0.1) {
          canvas.drawLine(postPositions[i], postPositions[j], railPaint);
        }
      }
    }
  }

  // ── Adjacent building check ─────────────────────────────────────────

  bool _hasAdjacentBuilding(
    int x, int y, Map<(int, int), BuildingData> occupied,
  ) {
    return occupied.containsKey((x + 1, y)) ||
        occupied.containsKey((x - 1, y)) ||
        occupied.containsKey((x, y + 1)) ||
        occupied.containsKey((x, y - 1));
  }

  // ── Buildings ───────────────────────────────────────────────────────

  void _drawBuildingSprite(
    Canvas canvas,
    BuildingData building,
    double x,
    double y,
    double tileW,
    double tileH,
    bool isSelected,
  ) {
    final type = _resolveType(building.type);
    final sprite = sprites.building(type);
    final config = SpriteConfig.getConfig(type);
    final healthAlpha = (building.health / 100).clamp(0.3, 1.0);

    if (sprite != null) {
      final srcW = sprite.width.toDouble();
      final srcH = sprite.height.toDouble();
      final src = Rect.fromLTWH(0, 0, srcW, srcH);

      final destW = tileW * 0.9;
      final destH = destW * (srcH / srcW);

      final baseY = y + tileH * 0.8;
      final dst = Rect.fromLTWH(
        x - destW / 2, baseY - destH, destW, destH,
      );

      _drawShadow(canvas, x, baseY, destW * 0.7, destH * 0.12);

      final paint = Paint()
        ..filterQuality = FilterQuality.none
        ..color = Color.fromRGBO(255, 255, 255, healthAlpha);
      canvas.drawImageRect(sprite, src, dst, paint);

      if (isDark) {
        canvas.drawRect(dst, _darkTintPaint);
      }

      _drawAnimationOverlays(canvas, config, dst, type);
    } else {
      _drawFallbackBuilding(canvas, building, x, y, tileW, tileH);
    }

    if (isSelected) {
      // Solid highlight ring instead of blurred glow
      canvas.drawCircle(
        Offset(x, y - tileH * 0.5),
        tileW * 0.35,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    if (building.health <= CityConstants.crackHealthThreshold) {
      _drawCracks(canvas, x, y, tileW, tileH, building.health);
    }

    if (building.health < 100) {
      _drawHealthBar(canvas, x, y - tileH * 0.2, tileW * 0.4, building.health);
    }

    if (building.level > 1) {
      _drawLevelStars(canvas, x, y - tileH * 0.6, tileW, building.level);
    }

    if (building.level >= 4) {
      _drawHighLevelGlow(canvas, x, y, tileW, tileH, building.level);
    }
  }

  String _resolveType(String type) => type == 'landmark' ? 'temple' : type;

  // ── Animation overlays ──────────────────────────────────────────────

  void _drawAnimationOverlays(
    Canvas canvas, SpriteConfig config, Rect dst, String type,
  ) {
    final sx = dst.width / config.spriteWidth;
    final sy = dst.height / config.spriteHeight;

    // Window glow
    if (config.windowOffsets.isNotEmpty) {
      final glow = 0.6 + 0.4 * sin(idleAnimation * 2 * pi);
      final windowPaint = Paint()
        ..color = Color.fromRGBO(255, 245, 157, glow)
        ..blendMode = BlendMode.screen;
      for (final offset in config.windowOffsets) {
        final cx = dst.left + offset.dx * sx;
        final cy = dst.top + offset.dy * sy;
        canvas.drawRect(
          Rect.fromCenter(
              center: Offset(cx, cy), width: 3 * sx, height: 3 * sy),
          windowPaint,
        );
      }
    }

    // Chimney smoke
    if (config.chimneyOffset != null) {
      final co = config.chimneyOffset!;
      final baseX = dst.left + co.dx * sx;
      final baseY = dst.top + co.dy * sy;
      for (int i = 0; i < 3; i++) {
        final phase = (idleAnimation + i * 0.33) % 1.0;
        final puffY = baseY - phase * 12 * sy;
        final puffAlpha = (1.0 - phase) * 0.3;
        final puffSize = (2 + phase * 3) * sx;
        final drift = _sway * 3 * sx * phase;
        canvas.drawCircle(
          Offset(baseX + drift, puffY),
          puffSize,
          Paint()..color = Colors.grey.withValues(alpha: puffAlpha),
        );
      }
    }

    // Pond ripple
    if (config.pondOffset != null) {
      final po = config.pondOffset!;
      final cx = dst.left + po.dx * sx;
      final cy = dst.top + po.dy * sy;
      final ripple = 1.0 + 0.08 * sin(idleAnimation * 2 * pi);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: 8 * sx * ripple,
          height: 4 * sy * ripple,
        ),
        Paint()..color = const Color(0xFF42A5F5).withValues(alpha: 0.25),
      );
    }

    // Star pulse
    if (config.starOffset != null) {
      final so = config.starOffset!;
      final cx = dst.left + so.dx * sx;
      final cy = dst.top + so.dy * sy;
      final pulse = 0.8 + 0.2 * sin(idleAnimation * 4 * pi);
      canvas.drawCircle(
        Offset(cx, cy),
        3 * sx * pulse,
        Paint()
          ..color = const Color(0xFFFFD700).withValues(alpha: 0.7 * pulse),
      );
    }
  }

  // ── Decorations ─────────────────────────────────────────────────────

  void _drawDecorationSprite(
    Canvas canvas, double x, double y, double w, double h, int gx, int gy,
  ) {
    final seed = gx * 31 + gy * 17;
    if (seed % 7 != 0) return;
    final random = Random(seed);

    final type = random.nextInt(3);
    final names = ['tree', 'bush', 'grass_tuft'];
    final sprite = sprites.decoration(names[type]);

    if (sprite != null) {
      final srcW = sprite.width.toDouble();
      final srcH = sprite.height.toDouble();
      final src = Rect.fromLTWH(0, 0, srcW, srcH);

      double destW;
      if (type == 0) {
        destW = w * 0.3;
      } else if (type == 1) {
        destW = w * 0.25;
      } else {
        destW = w * 0.15;
      }
      final destH = destW * (srcH / srcW);

      final baseY = y + h * 0.5;
      final dst = Rect.fromLTWH(x - destW / 2, baseY - destH, destW, destH);
      canvas.drawImageRect(sprite, src, dst, _spritePaint);

      if (isDark) {
        canvas.drawRect(dst, _darkTintLightPaint);
      }
    }
  }

  // ── Fallback building ───────────────────────────────────────────────

  void _drawFallbackBuilding(
    Canvas canvas,
    BuildingData building,
    double x,
    double y,
    double tileW,
    double tileH,
  ) {
    final visual = BuildingData.getVisual(building.type);
    final alpha = (building.health / 100).clamp(0.3, 1.0);
    final buildW = tileW * 0.45;
    final buildH = tileH * 1.8;
    final baseY = y + tileH * 0.3;

    _drawShadow(canvas, x, baseY + buildH * 0.1, buildW * 1.2, buildH * 0.3);

    final leftWall = Path()
      ..moveTo(x - buildW, baseY)
      ..lineTo(x, baseY + buildH * 0.3)
      ..lineTo(x, baseY - buildH)
      ..lineTo(x - buildW, baseY - buildH * 0.7)
      ..close();
    canvas.drawPath(
      leftWall,
      Paint()..color = visual.color.withValues(alpha: alpha * 0.85),
    );

    final rightWall = Path()
      ..moveTo(x + buildW, baseY)
      ..lineTo(x, baseY + buildH * 0.3)
      ..lineTo(x, baseY - buildH)
      ..lineTo(x + buildW, baseY - buildH * 0.7)
      ..close();
    canvas.drawPath(
      rightWall,
      Paint()..color = visual.color.withValues(alpha: alpha),
    );
  }

  // ── Drag target highlight ───────────────────────────────────────────

  void _drawDragTarget(
    Canvas canvas,
    double tileWidth,
    double tileHeight,
    double offsetX,
    double offsetY,
  ) {
    final (dtx, dty) = dragTarget!;
    final dtIsoX = offsetX + (dtx - dty) * tileWidth / 2;
    final dtIsoY = offsetY + (dtx + dty) * tileHeight / 2;

    final highlightColor = isDragValid
        ? const Color(0xFF4CAF50).withValues(alpha: 0.35)
        : const Color(0xFFF44336).withValues(alpha: 0.35);

    final highlightPath = Path()
      ..moveTo(dtIsoX, dtIsoY)
      ..lineTo(dtIsoX + tileWidth / 2, dtIsoY + tileHeight / 2)
      ..lineTo(dtIsoX, dtIsoY + tileHeight)
      ..lineTo(dtIsoX - tileWidth / 2, dtIsoY + tileHeight / 2)
      ..close();

    canvas.drawPath(highlightPath, Paint()..color = highlightColor);
    canvas.drawPath(
      highlightPath,
      Paint()
        ..color = (isDragValid
                ? const Color(0xFF4CAF50)
                : const Color(0xFFF44336))
            .withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Ghost building at valid drag target
    if (isDragValid && selectedBuildingId != null) {
      final dragBuilding = buildings.cast<BuildingData?>().firstWhere(
            (b) => b?.id == selectedBuildingId,
            orElse: () => null,
          );
      if (dragBuilding != null) {
        final ghostPaint = Paint()
          ..filterQuality = FilterQuality.none
          ..color = const Color.fromRGBO(255, 255, 255, 0.4);
        final type = _resolveType(dragBuilding.type);
        final sprite = sprites.building(type);
        if (sprite != null) {
          final srcW = sprite.width.toDouble();
          final srcH = sprite.height.toDouble();
          final src = Rect.fromLTWH(0, 0, srcW, srcH);
          final destW = tileWidth * 0.9;
          final destH = destW * (srcH / srcW);
          final baseY = dtIsoY + tileHeight * 0.8;
          final dst = Rect.fromLTWH(
            dtIsoX - destW / 2, baseY - destH, destW, destH,
          );
          canvas.drawImageRect(sprite, src, dst, ghostPaint);
        }
      }
    }
  }

  // ── Shared helpers ──────────────────────────────────────────────────

  void _drawCracks(
    Canvas canvas, double x, double y, double tileW, double tileH, int health,
  ) {
    final severity = ((CityConstants.crackHealthThreshold - health) /
            (CityConstants.crackHealthThreshold -
                CityConstants.destroyHealthThreshold))
        .clamp(0.0, 1.0);
    final crackAlpha = 0.3 + severity * 0.5;
    final crackPaint = Paint()
      ..color = Colors.black.withValues(alpha: crackAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 + severity;

    final baseY = y + tileH * 0.3;
    final w = tileW * 0.3;

    final crack1 = Path()
      ..moveTo(x - w * 0.3, baseY - tileH * 0.8)
      ..lineTo(x - w * 0.1, baseY - tileH * 0.5)
      ..lineTo(x + w * 0.1, baseY - tileH * 0.6)
      ..lineTo(x + w * 0.2, baseY - tileH * 0.3);
    canvas.drawPath(crack1, crackPaint);

    if (severity > 0.5) {
      final crack2 = Path()
        ..moveTo(x + w * 0.3, baseY - tileH * 1.0)
        ..lineTo(x + w * 0.15, baseY - tileH * 0.7)
        ..lineTo(x + w * 0.35, baseY - tileH * 0.4);
      canvas.drawPath(crack2, crackPaint);
    }
  }

  void _drawShadow(Canvas canvas, double x, double y, double w, double h) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: w, height: h),
      _shadowPaint,
    );
  }

  void _drawHealthBar(
    Canvas canvas, double x, double y, double width, int health,
  ) {
    const barHeight = 3.0;
    final bgRect = Rect.fromCenter(
      center: Offset(x, y), width: width, height: barHeight,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(2)),
      Paint()..color = Colors.red.withValues(alpha: 0.3),
    );

    final fillRect = Rect.fromLTWH(
      bgRect.left, bgRect.top, width * (health / 100), barHeight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, const Radius.circular(2)),
      Paint()..color = health > 50 ? Colors.green : Colors.red,
    );
  }

  void _drawLevelStars(
    Canvas canvas, double cx, double y, double tileW, int level,
  ) {
    final starSize = tileW * 0.06;
    final spacing = starSize * 2.2;
    final totalWidth = spacing * (level - 1);
    final startX = cx - totalWidth / 2;

    final pulse = 0.85 + 0.15 * sin(idleAnimation * 2 * pi);

    for (int i = 0; i < level; i++) {
      final sx = startX + i * spacing;
      canvas.drawCircle(
        Offset(sx, y),
        starSize * pulse,
        Paint()
          ..color = const Color(0xFFFFD700).withValues(alpha: 0.9 * pulse),
      );
      canvas.drawCircle(
        Offset(sx, y),
        starSize * 1.8 * pulse,
        Paint()
          ..color = const Color(0xFFFFD700).withValues(alpha: 0.15 * pulse),
      );
    }
  }

  void _drawHighLevelGlow(
    Canvas canvas, double x, double y, double tileW, double tileH, int level,
  ) {
    final intensity = level == 5 ? 0.2 : 0.12;
    final pulse = intensity + 0.05 * sin(idleAnimation * 3 * pi);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, y - tileH * 0.2),
        width: tileW * 0.6,
        height: tileH * 1.2,
      ),
      Paint()
        ..color = const Color(0xFFFFD700).withValues(alpha: pulse),
    );
  }

  // ── Citizens ────────────────────────────────────────────────────────

  static const _citizenColors = [
    Color(0xFF5C6BC0),
    Color(0xFF26A69A),
    Color(0xFFEF5350),
  ];

  void _drawCitizen(
    Canvas canvas,
    Citizen citizen,
    double tileW,
    double tileH,
    double offsetX,
    double offsetY,
  ) {
    final isoX = offsetX + (citizen.gridX - citizen.gridY) * tileW / 2;
    final isoY = offsetY + (citizen.gridX + citizen.gridY) * tileH / 2;
    final baseY = isoY + tileH * 0.5;

    final color = _citizenColors[citizen.variant % _citizenColors.length];

    final bodyW = tileW * 0.04;
    final bodyH = tileW * 0.07;
    final headR = tileW * 0.02;

    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(isoX, baseY - bodyH / 2),
        width: bodyW,
        height: bodyH,
      ),
      Paint()..color = color,
    );

    canvas.drawCircle(
      Offset(isoX, baseY - bodyH - headR * 0.5),
      headR,
      Paint()..color = const Color(0xFFFFCC80),
    );

    if (isDark) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(isoX, baseY - bodyH / 2),
          width: bodyW + 2,
          height: bodyH + headR * 2 + 2,
        ),
        _darkCitizenTintPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CityPainter old) =>
      old.buildings != buildings ||
      old.isDark != isDark ||
      old.selectedBuildingId != selectedBuildingId ||
      old.idleAnimation != idleAnimation ||
      old.buildingScales != buildingScales ||
      old.sprites != sprites ||
      old.dragTarget != dragTarget ||
      old.isDragValid != isDragValid ||
      old.isEditMode != isEditMode ||
      old.citizens != citizens;
}
