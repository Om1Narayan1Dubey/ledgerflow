import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_database.dart';

/// Creates the shared app database and closes it when the provider is disposed.
final databaseProvider = Provider<AppDatabase>((ref) {
  final AppDatabase database = AppDatabase();

  // Closes the database when Riverpod no longer needs this provider.
  ref.onDispose(() {
    database.close();
  });

  return database;
});
