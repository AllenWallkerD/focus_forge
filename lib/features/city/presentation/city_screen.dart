import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/city_constants.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../../../services/sprite_service.dart';
import '../domain/citizen_simulation.dart';
import '../domain/city_edit_notifier.dart';
import '../domain/city_notifier.dart';
import '../domain/building_data.dart';
import '../domain/day_night_state.dart';
import '../domain/weather_state.dart';
import 'building_detail_sheet.dart';
import 'city_edit_overlay.dart';
import 'city_painter.dart';
import 'day_night_overlay.dart';
import 'milestone_badge.dart';
import 'quest_panel.dart';
import 'weather_painter.dart';

class CityScreen extends ConsumerStatefulWidget {
  const CityScreen({super.key});

  @override
  ConsumerState<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends ConsumerState<CityScreen>
    with SingleTickerProviderStateMixin {
  static const _canvasSize = CityConstants.canvasSize;
  static const _maxScale = CityConstants.maxScale;

  String? _selectedBuildingId;
  final TransformationController _transformController =
      TransformationController();

  late final AnimationController _idleController;
  final CitizenSimulation _citizenSim = CitizenSimulation();
  Timer? _weatherTimer;
  Timer? _dayNightTimer;
  int _citizenTickCounter = 0;

  final Map<String, DateTime> _buildingAppearTimes = {};
  Set<String> _knownBuildingIds = {};
  bool _initialLoadDone = false;

  /// Minimum zoom scale — computed from viewport so the grid always covers it.
  double _minScale = CityConstants.defaultMinScale;

  @override
  void initState() {
    super.initState();

    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _idleController.addListener(_tickCitizens);

    _weatherTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) ref.read(weatherProvider.notifier).tick();
    });

    _dayNightTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) ref.read(dayNightProvider.notifier).tick();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initTransform();
    });
  }

  void _initTransform() {
    final viewSize = MediaQuery.of(context).size;
    _minScale =
        (max(viewSize.width, viewSize.height) / _canvasSize).clamp(0.5, 1.5);

    // Start slightly zoomed in from minimum for a comfortable view.
    final initialScale = (_minScale * CityConstants.initialScaleBoost).clamp(_minScale, _maxScale);
    final tx = (viewSize.width - _canvasSize * initialScale) / 2;
    final ty = (viewSize.height - _canvasSize * initialScale) / 2;

    _transformController.value = Matrix4.identity()
      ..translate(tx, ty)
      ..scale(initialScale, initialScale);

    if (mounted) setState(() {});
  }

  /// Zoom toward the viewport center, clamped to [_minScale, _maxScale] and
  /// boundary-safe so the canvas never recedes past the viewport edges.
  void _zoomBy(double factor) {
    final matrix = _transformController.value;
    final currentScale = matrix.getMaxScaleOnAxis();
    final targetScale = (currentScale * factor).clamp(_minScale, _maxScale);
    if ((targetScale - currentScale).abs() < 0.001) return;

    final viewSize = MediaQuery.of(context).size;
    final viewCenter = Offset(viewSize.width / 2, viewSize.height / 2);

    // Which child point is currently at the viewport center?
    final tx = matrix.storage[12];
    final ty = matrix.storage[13];
    final childX = (viewCenter.dx - tx) / currentScale;
    final childY = (viewCenter.dy - ty) / currentScale;

    // New translation keeping that point at center.
    var newTx = viewCenter.dx - childX * targetScale;
    var newTy = viewCenter.dy - childY * targetScale;

    // Clamp so child edges don't go past viewport edges.
    final rendered = _canvasSize * targetScale;
    if (rendered >= viewSize.width) {
      newTx = newTx.clamp(viewSize.width - rendered, 0.0);
    } else {
      newTx = (viewSize.width - rendered) / 2;
    }
    if (rendered >= viewSize.height) {
      newTy = newTy.clamp(viewSize.height - rendered, 0.0);
    } else {
      newTy = (viewSize.height - rendered) / 2;
    }

    _transformController.value = Matrix4.identity()
      ..translate(newTx, newTy)
      ..scale(targetScale, targetScale);
  }

  void _tickCitizens() {
    _citizenTickCounter++;
    if (_citizenTickCounter % 2 != 0) return;

    final city = ref.read(cityProvider);
    if (city.isLoading) return;

    _citizenSim.update(
      population: city.population,
      buildings: city.buildings,
    );
  }

  @override
  void dispose() {
    _idleController.removeListener(_tickCitizens);
    _idleController.dispose();
    _transformController.dispose();
    _weatherTimer?.cancel();
    _dayNightTimer?.cancel();
    super.dispose();
  }

  // ── Pop-in animation ──────────────────────────────────────────────────

  void _trackNewBuildings(List<BuildingData> buildings) {
    final currentIds =
        buildings.map((b) => b.id).whereType<String>().toSet();

    if (!_initialLoadDone) {
      _knownBuildingIds = currentIds;
      _initialLoadDone = true;
      return;
    }

    final newIds = currentIds.difference(_knownBuildingIds);
    if (newIds.isNotEmpty) {
      final now = DateTime.now();
      for (final id in newIds) {
        _buildingAppearTimes[id] = now;
      }
    }
    _knownBuildingIds = currentIds;
  }

  Map<String, double> _getBuildingScales() {
    if (_buildingAppearTimes.isEmpty) return const {};

    final now = DateTime.now();
    final scales = <String, double>{};
    final done = <String>[];

    for (final entry in _buildingAppearTimes.entries) {
      final elapsed = now.difference(entry.value).inMilliseconds;
      if (elapsed >= 800) {
        done.add(entry.key);
      } else {
        final t = (elapsed / 800).clamp(0.0, 1.0);
        scales[entry.key] = Curves.elasticOut.transform(t);
      }
    }

    for (final id in done) {
      _buildingAppearTimes.remove(id);
    }

    return scales;
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final city = ref.watch(cityProvider);
    final editState = ref.watch(cityEditProvider);
    final spriteService = ref.watch(spriteServiceProvider);
    final weather = ref.watch(weatherProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!city.isLoading) {
      _trackNewBuildings(city.buildings);
    }

    if (city.isLoading || !spriteService.isLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final displayBuildings =
        editState.isEditing ? editState.draftBuildings : city.buildings;

    return Scaffold(
      body: Stack(
        children: [
          // ── Full-screen interactive map ─────────────────────────────
          Positioned.fill(
            child: Container(
              color: isDark
                  ? const Color(0xFF1A2E1A)
                  : const Color(0xFFD5E8B0),
              child: InteractiveViewer(
                transformationController: _transformController,
                constrained: false,
                minScale: _minScale,
                maxScale: _maxScale,
                boundaryMargin: EdgeInsets.zero,
                child: GestureDetector(
                  onTapDown: editState.isEditing
                      ? null
                      : (details) =>
                          _handleTap(details, city, _canvasSize),
                  onLongPressStart: editState.isEditing
                      ? (details) => _handleLongPressStart(
                          details, displayBuildings, _canvasSize)
                      : null,
                  onLongPressMoveUpdate: editState.isEditing
                      ? (details) =>
                          _handleLongPressMove(details, _canvasSize)
                      : null,
                  onLongPressEnd: editState.isEditing
                      ? (_) =>
                          ref.read(cityEditProvider.notifier).endDrag()
                      : null,
                  child: SizedBox(
                    width: _canvasSize,
                    height: _canvasSize,
                    child: AnimatedBuilder(
                      animation: _idleController,
                      builder: (context, _) {
                        return Stack(
                          children: [
                            CustomPaint(
                              painter: CityPainter(
                                buildings: displayBuildings,
                                sprites: spriteService.sheet,
                                isDark: isDark,
                                selectedBuildingId: editState.isEditing
                                    ? editState.draggingBuildingId
                                    : _selectedBuildingId,
                                idleAnimation: _idleController.value,
                                buildingScales: _getBuildingScales(),
                                dragTarget: editState.dragTarget,
                                isDragValid: editState.isDragValid,
                                isEditMode: editState.isEditing,
                                citizens: _citizenSim.citizens,
                              ),
                              size: const Size(
                                  _canvasSize, _canvasSize),
                            ),
                            const Positioned.fill(
                              child: RepaintBoundary(
                                child: DayNightOverlay(),
                              ),
                            ),
                            if (weather.isActive)
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: WeatherOverlayPainter(
                                      weatherType: weather.type,
                                      animation:
                                          _idleController.value,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Top overlay — city name + XP ───────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    (isDark ? Colors.black : Colors.white)
                        .withValues(alpha: 0.9),
                    (isDark ? Colors.black : Colors.white)
                        .withValues(alpha: 0.0),
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        city.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const MilestoneBadge(),
                                  ],
                                ),
                                Text(
                                  'Lv${city.level} • ${city.buildings.length} bldg • ${city.population} pop',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.gold
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Pixel.coin,
                                    color: AppColors.gold, size: 18),
                                const SizedBox(width: 4),
                                Text(
                                  '${city.totalXp} XP',
                                  style: TextStyle(
                                    color: AppColors.gold,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _XpProgressBar(city: city),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Bottom overlay — building stats ────────────────────────
          if (!editState.isEditing)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      (isDark ? Colors.black : Colors.white)
                          .withValues(alpha: 0.9),
                      (isDark ? Colors.black : Colors.white)
                          .withValues(alpha: 0.0),
                    ],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(16, 24, 16, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_selectedBuildingId != null &&
                            city.buildings.any(
                                (b) => b.id == _selectedBuildingId))
                          _BuildingInfo(
                            building: city.buildings.firstWhere(
                              (b) => b.id == _selectedBuildingId,
                            ),
                            onClose: () => setState(
                                () => _selectedBuildingId = null),
                          ),
                        if (_selectedBuildingId == null)
                          _BuildingStats(buildings: city.buildings),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Edit mode overlay
          if (editState.isEditing) const CityEditOverlay(),

          // ── Zoom controls + edit button ────────────────────────────
          Positioned(
            right: 16,
            bottom: editState.isEditing ? 180 : 120,
            child: SafeArea(
              child: Column(
                children: [
                  if (!editState.isEditing)
                    _MapButton(
                      icon: Pixel.edit,
                      onTap: () {
                        setState(() => _selectedBuildingId = null);
                        ref
                            .read(cityEditProvider.notifier)
                            .enterEditMode();
                      },
                    ),
                  if (!editState.isEditing) const SizedBox(height: 8),
                  _MapButton(
                    icon: Pixel.plus,
                    onTap: () => _zoomBy(CityConstants.zoomInFactor),
                  ),
                  const SizedBox(height: 8),
                  _MapButton(
                    icon: Pixel.minus,
                    onTap: () => _zoomBy(CityConstants.zoomOutFactor),
                  ),
                ],
              ),
            ),
          ),

          // Quest FAB
          if (!editState.isEditing)
            Positioned(
              left: 16,
              bottom: 120,
              child: SafeArea(
                child: _MapButton(
                  icon: Pixel.flag,
                  onTap: () => showQuestPanel(context),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Tap / gesture handling ────────────────────────────────────────────

  void _handleTap(
      TapDownDetails details, CityState city, double canvasSize) {
    const gridSize = CityConstants.gridSize;
    final tileWidth = canvasSize / (gridSize + 1);
    final tileHeight = tileWidth * 0.5;
    final offsetX = canvasSize / 2;
    final offsetY = (canvasSize - gridSize * tileHeight) / 2;

    final tapX = details.localPosition.dx;
    final tapY = details.localPosition.dy;

    String? tapped;
    double closestDist = double.infinity;

    for (final building in city.buildings) {
      final isoX =
          offsetX + (building.gridX - building.gridY) * tileWidth / 2;
      final isoY =
          offsetY + (building.gridX + building.gridY) * tileHeight / 2;
      final buildingCenterY = isoY - tileHeight * 0.8;

      final dist =
          (tapX - isoX).abs() + (tapY - buildingCenterY).abs();
      if (dist < tileWidth * 0.7 && dist < closestDist) {
        closestDist = dist;
        tapped = building.id;
      }
    }

    if (tapped != null && tapped != _selectedBuildingId) {
      setState(() => _selectedBuildingId = tapped);
    } else if (tapped != null && tapped == _selectedBuildingId) {
      final building =
          city.buildings.firstWhere((b) => b.id == tapped);
      showBuildingDetailSheet(context, building);
    } else {
      setState(() => _selectedBuildingId = null);
    }
  }

  void _handleLongPressStart(
    LongPressStartDetails details,
    List<BuildingData> buildings,
    double canvasSize,
  ) {
    final id =
        _findBuildingAt(details.localPosition, buildings, canvasSize);
    if (id != null) {
      ref.read(cityEditProvider.notifier).startDrag(id);
    }
  }

  void _handleLongPressMove(
    LongPressMoveUpdateDetails details,
    double canvasSize,
  ) {
    final gridPos = _isoToGrid(details.localPosition, canvasSize);
    if (gridPos != null) {
      ref.read(cityEditProvider.notifier).updateDragTarget(
            gridPos.$1,
            gridPos.$2,
          );
    }
  }

  String? _findBuildingAt(
    Offset position,
    List<BuildingData> buildings,
    double canvasSize,
  ) {
    const gridSize = CityConstants.gridSize;
    final tileWidth = canvasSize / (gridSize + 1);
    final tileHeight = tileWidth * 0.5;
    final offsetX = canvasSize / 2;
    final offsetY = (canvasSize - gridSize * tileHeight) / 2;

    String? closest;
    double closestDist = double.infinity;

    for (final building in buildings) {
      final isoX =
          offsetX + (building.gridX - building.gridY) * tileWidth / 2;
      final isoY =
          offsetY + (building.gridX + building.gridY) * tileHeight / 2;
      final buildingCenterY = isoY - tileHeight * 0.8;

      final dist = (position.dx - isoX).abs() +
          (position.dy - buildingCenterY).abs();
      if (dist < tileWidth * 0.7 && dist < closestDist) {
        closestDist = dist;
        closest = building.id;
      }
    }

    return closest;
  }

  (int, int)? _isoToGrid(Offset position, double canvasSize) {
    const gridSize = CityConstants.gridSize;
    final tileWidth = canvasSize / (gridSize + 1);
    final tileHeight = tileWidth * 0.5;
    final offsetX = canvasSize / 2;
    final offsetY = (canvasSize - gridSize * tileHeight) / 2;

    final dx = position.dx - offsetX;
    final dy = position.dy - offsetY - tileHeight / 2;

    final gx = (dx / tileWidth + dy / tileHeight).round();
    final gy = (dy / tileHeight - dx / tileWidth).round();

    if (gx >= 0 && gx < gridSize && gy >= 0 && gy < gridSize) {
      return (gx, gy);
    }
    return null;
  }
}

// ── Helper widgets (unchanged) ──────────────────────────────────────────

class _MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (isDark ? Colors.black : Colors.white)
              .withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20),
      ),
    );
  }
}

class _XpProgressBar extends StatelessWidget {
  final CityState city;

  const _XpProgressBar({required this.city});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Next level',
              style: TextStyle(fontSize: 12, color: AppColors.textLight),
            ),
            Text(
              '${city.totalXp} / ${city.xpForNextLevel} XP',
              style: TextStyle(fontSize: 12, color: AppColors.textLight),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: city.levelProgress.clamp(0.0, 1.0),
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(AppColors.primary),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _BuildingInfo extends StatelessWidget {
  final BuildingData building;
  final VoidCallback onClose;

  const _BuildingInfo({required this.building, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final visual = BuildingData.getVisual(building.type);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkCard : Colors.white)
            .withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: visual.color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(visual.icon, color: visual.color, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visual.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Pixel.heart,
                      size: 14,
                      color:
                          building.health > 50 ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${building.health}% health',
                      style: TextStyle(
                        color: AppColors.textLight,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(Pixel.grid,
                        size: 14, color: AppColors.textLight),
                    const SizedBox(width: 4),
                    Text(
                      '(${building.gridX}, ${building.gridY})',
                      style: TextStyle(
                        color: AppColors.textLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Pixel.close, size: 20),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _BuildingStats extends StatelessWidget {
  final List<BuildingData> buildings;

  const _BuildingStats({required this.buildings});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final counts = <String, int>{};
    for (final b in buildings) {
      final type = b.type == 'landmark' ? 'temple' : b.type;
      counts[type] = (counts[type] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final shown = sorted.take(6).toList();

    final displayTypes = shown.isEmpty
        ? CityConstants.buildingTypes
            .take(5)
            .map((t) => MapEntry(t, 0))
            .toList()
        : shown;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkCard : Colors.white)
            .withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: displayTypes.map((entry) {
          final visual = BuildingData.getVisual(entry.key);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(visual.icon, color: visual.color, size: 20),
              ),
              const SizedBox(height: 4),
              Text(
                '${entry.value}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
