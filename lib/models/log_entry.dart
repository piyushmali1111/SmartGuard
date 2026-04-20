class LogEntry {
  final String id;
  final String event;
  final String method;
  final String user;
  final int time;
  final String details;

  const LogEntry({
    required this.id,
    required this.event,
    required this.method,
    required this.user,
    required this.time,
    this.details = '',
  });

  factory LogEntry.fromMap(String id, Map<dynamic, dynamic> map) {
    return LogEntry(
      id: id,
      event: map['event'] as String? ?? '',
      method: map['method'] as String? ?? 'APP',
      user: map['user'] as String? ?? '',
      time: (map['time'] as num?)?.toInt() ?? 0,
      details: map['details'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'event': event,
      'method': method,
      'user': user,
      'time': time,
      'details': details,
    };
  }

  String get eventDisplayName {
    switch (event.toUpperCase()) {
      case 'DOOR_OPENED':
        return 'Door Opened';
      case 'DOOR_CLOSED':
        return 'Door Closed';
      case 'INTRUSION':
        return 'Intrusion Detected';
      case 'UNAUTHORIZED_RFID':
        return 'Unauthorized RFID';
      case 'SAFETY_LOCK':
        return 'Safety Lock';
      case 'RFID_SCAN':
        return 'RFID Scan';
      case 'AUTH_FAILED':
        return 'Auth Failed';
      default:
        return event;
    }
  }

  String get category {
    switch (event.toUpperCase()) {
      case 'DOOR_OPENED':
      case 'DOOR_CLOSED':
        return 'Door';
      case 'INTRUSION':
      case 'AUTH_FAILED':
        return 'Security';
      case 'UNAUTHORIZED_RFID':
      case 'RFID_SCAN':
        return 'RFID';
      case 'SAFETY_LOCK':
        return 'Security';
      default:
        return 'Door';
    }
  }
}
