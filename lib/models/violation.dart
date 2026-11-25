import 'journal_event.dart';

/// Показатель, вышедший за порог.
class Violation {
  const Violation({
    required this.id,
    required this.title,
    required this.detail,
    required this.resolved,
    required this.severity,
  });

  final String id;
  final String title;
  final String detail;
  final String resolved;
  final EventSeverity severity;
}
