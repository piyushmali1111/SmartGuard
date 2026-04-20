import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/garage_state.dart';
import '../services/garage_service.dart';

final garageStateProvider = StreamProvider<GarageState>((ref) {
  final service = ref.watch(garageServiceProvider);
  return service.garageStream;
});

final alertsProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final service = ref.watch(garageServiceProvider);
  return service.alertsStream.map((event) {
    if (event.snapshot.value == null) return {};
    return Map<String, dynamic>.from(event.snapshot.value as Map<dynamic, dynamic>);
  });
});
