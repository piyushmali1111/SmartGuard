import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/rssi_point.dart';
import '../services/garage_service.dart';

final rssiProvider = StateNotifierProvider<RssiNotifier, RssiData>((ref) {
  final service = ref.watch(garageServiceProvider);
  return RssiNotifier(service);
});

class RssiNotifier extends StateNotifier<RssiData> {
  static const int maxBufferSize = 50;
  final GarageService _service;
  StreamSubscription? _sub1;
  StreamSubscription? _sub2;
  StreamSubscription? _sub3;

  RssiNotifier(this._service) : super(const RssiData()) {
    _startListening();
  }

  void _startListening() {
    _sub1 = _service.rssiNode1Stream().listen((event) {
      if (event.snapshot.value == null) return;
      final data = event.snapshot.value as Map<dynamic, dynamic>;
      final point = RssiPoint(
        value: (data['value'] as num).toDouble(),
        timestamp: data['timestamp'] as int,
      );
      final updated = List<RssiPoint>.from(state.node1)..add(point);
      if (updated.length > maxBufferSize) updated.removeAt(0);
      state = state.copyWith(node1: updated);
    });

    _sub2 = _service.rssiNode2Stream().listen((event) {
      if (event.snapshot.value == null) return;
      final data = event.snapshot.value as Map<dynamic, dynamic>;
      final point = RssiPoint(
        value: (data['value'] as num).toDouble(),
        timestamp: data['timestamp'] as int,
      );
      final updated = List<RssiPoint>.from(state.node2)..add(point);
      if (updated.length > maxBufferSize) updated.removeAt(0);
      state = state.copyWith(node2: updated);
    });

    _sub3 = _service.rssiNode3Stream().listen((event) {
      if (event.snapshot.value == null) return;
      final data = event.snapshot.value as Map<dynamic, dynamic>;
      final point = RssiPoint(
        value: (data['value'] as num).toDouble(),
        timestamp: data['timestamp'] as int,
      );
      final updated = List<RssiPoint>.from(state.node3)..add(point);
      if (updated.length > maxBufferSize) updated.removeAt(0);
      state = state.copyWith(node3: updated);
    });
  }

  @override
  void dispose() {
    _sub1?.cancel();
    _sub2?.cancel();
    _sub3?.cancel();
    super.dispose();
  }
}
