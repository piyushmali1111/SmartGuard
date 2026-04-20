class GarageState {
  final String status;
  final bool presence;
  final bool safetyLock;
  final String command;
  final int doorPosition;
  final int lastUpdated;

  const GarageState({
    this.status = 'closed',
    this.presence = false,
    this.safetyLock = false,
    this.command = 'none',
    this.doorPosition = 0,
    this.lastUpdated = 0,
  });

  bool get isOpen => status == 'open';
  bool get isClosed => status == 'closed';
  bool get isOpening => status == 'opening';
  bool get isClosing => status == 'closing';
  bool get isCommandPending => command != 'none';

  bool get isEspOnline {
    if (lastUpdated == 0) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    return (now - lastUpdated) < 30000; // 30 seconds
  }

  factory GarageState.fromMap(Map<dynamic, dynamic> map) {
    return GarageState(
      status: map['status'] as String? ?? 'closed',
      presence: map['presence'] as bool? ?? false,
      safetyLock: map['safetyLock'] as bool? ?? false,
      command: map['command'] as String? ?? 'none',
      doorPosition: (map['doorPosition'] as num?)?.toInt() ?? 0,
      lastUpdated: (map['lastUpdated'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'presence': presence,
      'safetyLock': safetyLock,
      'command': command,
      'doorPosition': doorPosition,
      'lastUpdated': lastUpdated,
    };
  }

  GarageState copyWith({
    String? status,
    bool? presence,
    bool? safetyLock,
    String? command,
    int? doorPosition,
    int? lastUpdated,
  }) {
    return GarageState(
      status: status ?? this.status,
      presence: presence ?? this.presence,
      safetyLock: safetyLock ?? this.safetyLock,
      command: command ?? this.command,
      doorPosition: doorPosition ?? this.doorPosition,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
