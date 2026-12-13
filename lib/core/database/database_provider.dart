import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final AppDatabase database = AppDatabase();

  ref.onDispose(() {
    database.close();
  });

  return database;
});
