import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'account_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final AppDatabase database = ref.watch(databaseProvider);
  return AccountRepository(database);
});

final accountsStreamProvider = StreamProvider<List<Account>>((ref) {
  final AccountRepository repository = ref.watch(accountRepositoryProvider);
  return repository.watchAllAccounts();
});