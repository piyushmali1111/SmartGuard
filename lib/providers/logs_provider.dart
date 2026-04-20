import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/log_entry.dart';
import '../services/garage_service.dart';

final logsProvider = StreamProvider<List<LogEntry>>((ref) {
  final service = ref.watch(garageServiceProvider);
  return service.logsStream;
});

final logFilterProvider = StateProvider<String>((ref) => 'All');

final filteredLogsProvider = Provider<AsyncValue<List<LogEntry>>>((ref) {
  final logsAsync = ref.watch(logsProvider);
  final filter = ref.watch(logFilterProvider);

  return logsAsync.whenData((logs) {
    if (filter == 'All') return logs;
    return logs.where((log) => log.category == filter).toList();
  });
});
