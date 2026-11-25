enum EventSeverity { info, warning, critical }

extension EventSeverityText on EventSeverity {
  String get label => switch (this) {
        EventSeverity.info => 'Информация',
        EventSeverity.warning => 'Внимание',
        EventSeverity.critical => 'Критично',
      };
}

/// Запись журнала: датчик вышел за порог или вернулся в норму.
class JournalEvent {
  const JournalEvent({
    required this.id,
    required this.time,
    required this.severity,
    required this.title,
    required this.detail,
  });

  final String id;
  final DateTime time;
  final EventSeverity severity;
  final String title;
  final String detail;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'time': time.millisecondsSinceEpoch,
        'severity': severity.index,
        'title': title,
        'detail': detail,
      };

  factory JournalEvent.fromJson(Map<String, dynamic> json) => JournalEvent(
        id: json['id'] as String,
        time: DateTime.fromMillisecondsSinceEpoch((json['time'] as num).toInt()),
        severity: EventSeverity.values[(json['severity'] as num).toInt()],
        title: json['title'] as String,
        detail: json['detail'] as String,
      );
}
