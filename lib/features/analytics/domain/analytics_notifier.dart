import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/analytics_repository.dart';
import '../../../shared/providers/session_event_provider.dart';
import '../../../services/supabase_service.dart';
import 'analytics_state.dart';

class AnalyticsNotifier extends Notifier<AnalyticsState> {
  @override
  AnalyticsState build() {
    ref.watch(sessionCompletedProvider);
    _load();
    return const AnalyticsState();
  }

  Future<void> _load() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    final repo = ref.read(analyticsRepositoryProvider);

    try {
      final sessions = await repo.loadSessions(userId);
      state = state.copyWith(
        sessions: sessions,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load session history.',
      );
    }
  }

  Future<void> refresh() async => _load();
}

final analyticsProvider =
    NotifierProvider<AnalyticsNotifier, AnalyticsState>(() {
  return AnalyticsNotifier();
});
