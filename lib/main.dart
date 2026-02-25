import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'services/supabase_service.dart';
import 'services/sync_service.dart';
import 'services/notification_service.dart';
import 'services/sound_service.dart';
import 'services/sprite_service.dart';
import 'shared/providers/theme_mode_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await SupabaseService.initialize();

  final container = ProviderContainer();
  // Eagerly initialize to start background sync for offline sessions
  container.read(syncServiceProvider);
  // Initialize notifications and sounds
  await container.read(notificationServiceProvider).initialize();
  await container.read(soundServiceProvider).initialize();
  await container.read(spriteServiceProvider).initialize();

  runApp(UncontrolledProviderScope(
    container: container,
    child: const FocusForgeApp(),
  ));
}

class FocusForgeApp extends ConsumerWidget {
  const FocusForgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'FocusForge',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
