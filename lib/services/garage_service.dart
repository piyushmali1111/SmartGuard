import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/db_paths.dart';
import '../models/garage_state.dart';
import '../models/log_entry.dart';
import '../models/garage_user.dart';

final garageServiceProvider = Provider<GarageService>((ref) => GarageService());

class GarageService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  // ─── Garage State Stream ───
  Stream<GarageState> get garageStream {
    return _db.child(DbPaths.garage).onValue.map((event) {
      if (event.snapshot.value == null) return const GarageState();
      return GarageState.fromMap(event.snapshot.value as Map<dynamic, dynamic>);
    });
  }

  // ─── Send Command ───
  Future<void> sendCommand(String command) async {
    await _db.child(DbPaths.garage).update({
      'command': command,
      'lastUpdated': ServerValue.timestamp,
    });
  }

  // ─── Toggle Safety Lock ───
  Future<void> toggleSafetyLock(bool value) async {
    await _db.child(DbPaths.garageSafetyLock).set(value);
  }

  // ─── RSSI Streams ───
  Stream<DatabaseEvent> rssiNode1Stream() =>
      _db.child(DbPaths.rssiNode1).onValue;
  Stream<DatabaseEvent> rssiNode2Stream() =>
      _db.child(DbPaths.rssiNode2).onValue;
  Stream<DatabaseEvent> rssiNode3Stream() =>
      _db.child(DbPaths.rssiNode3).onValue;

  // ─── Alerts Stream ───
  Stream<DatabaseEvent> get alertsStream =>
      _db.child(DbPaths.alerts).onValue;

  // ─── Logs ───
  Stream<List<LogEntry>> get logsStream {
    return _db
        .child(DbPaths.logs)
        .orderByChild('time')
        .limitToLast(50)
        .onValue
        .map((event) {
      if (event.snapshot.value == null) return <LogEntry>[];
      final map = event.snapshot.value as Map<dynamic, dynamic>;
      final entries = map.entries.map((e) {
        return LogEntry.fromMap(e.key.toString(), e.value as Map<dynamic, dynamic>);
      }).toList();
      entries.sort((a, b) => b.time.compareTo(a.time));
      return entries;
    });
  }

  Future<void> addLog({
    required String event,
    required String method,
    required String userId,
    String details = '',
  }) async {
    await _db.child(DbPaths.logs).push().set({
      'event': event,
      'method': method,
      'user': userId,
      'time': ServerValue.timestamp,
      'details': details,
    });
  }

  // ─── Users ───
  Stream<List<GarageUser>> get usersStream {
    return _db.child(DbPaths.users).onValue.map((event) {
      if (event.snapshot.value == null) return <GarageUser>[];
      final map = event.snapshot.value as Map<dynamic, dynamic>;
      return map.entries.map((e) {
        return GarageUser.fromMap(e.key.toString(), e.value as Map<dynamic, dynamic>);
      }).toList();
    });
  }

  Future<void> addUser(GarageUser user) async {
    await _db.child('${DbPaths.users}/${user.uid}').set(user.toMap());
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _db.child('${DbPaths.users}/$uid').update(data);
  }

  Future<void> removeUser(String uid) async {
    await _db.child('${DbPaths.users}/$uid').remove();
  }
}
