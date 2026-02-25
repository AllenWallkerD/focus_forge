import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/city_constants.dart';
import '../../../services/sound_service.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../data/city_repository.dart';
import 'building_data.dart';
import 'city_notifier.dart';

class CityEditState {
  final bool isEditing;
  final List<BuildingData> draftBuildings;
  final String? draggingBuildingId;
  final (int, int)? dragTarget;
  final bool isDragValid;
  final int moveCount;
  final bool isSaving;

  const CityEditState({
    this.isEditing = false,
    this.draftBuildings = const [],
    this.draggingBuildingId,
    this.dragTarget,
    this.isDragValid = false,
    this.moveCount = 0,
    this.isSaving = false,
  });

  CityEditState copyWith({
    bool? isEditing,
    List<BuildingData>? draftBuildings,
    String? Function()? draggingBuildingId,
    (int, int)? Function()? dragTarget,
    bool? isDragValid,
    int? moveCount,
    bool? isSaving,
  }) {
    return CityEditState(
      isEditing: isEditing ?? this.isEditing,
      draftBuildings: draftBuildings ?? this.draftBuildings,
      draggingBuildingId: draggingBuildingId != null
          ? draggingBuildingId()
          : this.draggingBuildingId,
      dragTarget: dragTarget != null ? dragTarget() : this.dragTarget,
      isDragValid: isDragValid ?? this.isDragValid,
      moveCount: moveCount ?? this.moveCount,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

class CityEditNotifier extends Notifier<CityEditState> {
  @override
  CityEditState build() => const CityEditState();

  /// Enter edit mode — snapshot current buildings as draft.
  void enterEditMode() {
    final city = ref.read(cityProvider);
    state = CityEditState(
      isEditing: true,
      draftBuildings: List.of(city.buildings),
    );
  }

  /// Cancel edit mode — discard all moves.
  void cancelEdit() {
    state = const CityEditState();
  }

  /// Start dragging a building.
  void startDrag(String buildingId) {
    state = state.copyWith(
      draggingBuildingId: () => buildingId,
    );
  }

  /// Update drag target position as the user moves their finger.
  void updateDragTarget(int gridX, int gridY) {
    if (state.draggingBuildingId == null) return;

    final isValid = _isValidTarget(gridX, gridY, state.draggingBuildingId!);
    state = state.copyWith(
      dragTarget: () => (gridX, gridY),
      isDragValid: isValid,
    );
  }

  /// End drag — snap building to target if valid, else return to original.
  void endDrag() {
    final dragId = state.draggingBuildingId;
    final target = state.dragTarget;
    final valid = state.isDragValid;

    if (dragId == null || target == null || !valid) {
      // Cancel drag — return to original position
      state = state.copyWith(
        draggingBuildingId: () => null,
        dragTarget: () => null,
        isDragValid: false,
      );
      return;
    }

    // Move the building in the draft
    final updated = state.draftBuildings.map((b) {
      if (b.id == dragId) {
        return b.copyWith(gridX: target.$1, gridY: target.$2);
      }
      return b;
    }).toList();

    state = state.copyWith(
      draftBuildings: updated,
      draggingBuildingId: () => null,
      dragTarget: () => null,
      isDragValid: false,
      moveCount: state.moveCount + 1,
    );
  }

  /// Save the draft layout to the database.
  Future<void> saveLayout() async {
    if (state.moveCount == 0) {
      cancelEdit();
      return;
    }

    state = state.copyWith(isSaving: true);

    final repo = ref.read(cityRepositoryProvider);
    final success = await repo.updateBuildingPositions(state.draftBuildings);

    if (success) {
      ref.read(soundServiceProvider).playBuildingPlaced();
      ref.read(appNotificationProvider.notifier).show(
            'Layout saved! ${state.moveCount} building${state.moveCount > 1 ? 's' : ''} moved.',
          );
      // Refresh city to pick up new positions
      await ref.read(cityProvider.notifier).refresh();
    } else {
      ref.read(appNotificationProvider.notifier).show(
            'Could not save layout. Try again.',
            isError: true,
          );
    }

    state = const CityEditState();
  }

  /// Check if target cell is a valid placement for the dragged building.
  bool _isValidTarget(int x, int y, String excludeBuildingId) {
    if (x < 0 || x >= CityConstants.gridSize ||
        y < 0 || y >= CityConstants.gridSize) {
      return false;
    }

    // Build occupied set excluding the building being moved
    final occupied = <String>{};
    for (final b in state.draftBuildings) {
      if (b.id == excludeBuildingId) continue;
      occupied.add('${b.gridX},${b.gridY}');
    }

    // Cell must be empty
    if (occupied.contains('$x,$y')) return false;

    // Check cardinal neighbor constraint
    return _isValidPlacement(x, y, occupied);
  }

  static const _cardinalDirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];

  static bool _isValidPlacement(int x, int y, Set<String> occupied) {
    int newCount = 0;
    for (final (dx, dy) in _cardinalDirs) {
      if (occupied.contains('${x + dx},${y + dy}')) newCount++;
    }
    if (newCount > CityConstants.maxCardinalNeighbors) return false;

    for (final (dx, dy) in _cardinalDirs) {
      final nx = x + dx;
      final ny = y + dy;
      if (!occupied.contains('$nx,$ny')) continue;

      int count = 1;
      for (final (dx2, dy2) in _cardinalDirs) {
        final nnx = nx + dx2;
        final nny = ny + dy2;
        if (nnx == x && nny == y) continue;
        if (occupied.contains('$nnx,$nny')) count++;
      }
      if (count > CityConstants.maxCardinalNeighbors) return false;
    }

    return true;
  }
}

final cityEditProvider =
    NotifierProvider<CityEditNotifier, CityEditState>(
  () => CityEditNotifier(),
);
