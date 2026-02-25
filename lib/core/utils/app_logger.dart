import 'dart:developer' as dev;

/// Lightweight logger that writes to dart:developer log.
/// Provides structured context for catch blocks.
class AppLogger {
  static void error(String context, Object error, [StackTrace? stack]) {
    dev.log(
      '$context: $error',
      name: 'FocusForge',
      error: error,
      stackTrace: stack,
      level: 1000, // SEVERE
    );
  }

  static void warning(String context, Object error, [StackTrace? stack]) {
    dev.log(
      '$context: $error',
      name: 'FocusForge',
      error: error,
      stackTrace: stack,
      level: 900, // WARNING
    );
  }

  static void info(String message) {
    dev.log(
      message,
      name: 'FocusForge',
      level: 800, // INFO
    );
  }
}
