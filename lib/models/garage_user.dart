class GarageUser {
  final String uid;
  final String name;
  final String email;
  final String rfid;
  final String role;
  final int addedAt;

  const GarageUser({
    required this.uid,
    required this.name,
    required this.email,
    this.rfid = '',
    this.role = 'member',
    this.addedAt = 0,
  });

  bool get isOwner => role == 'owner';
  bool get isMember => role == 'member';

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '??';
  }

  factory GarageUser.fromMap(String uid, Map<dynamic, dynamic> map) {
    return GarageUser(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      rfid: map['rfid'] as String? ?? '',
      role: map['role'] as String? ?? 'member',
      addedAt: (map['addedAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'rfid': rfid,
      'role': role,
      'addedAt': addedAt,
    };
  }
}
