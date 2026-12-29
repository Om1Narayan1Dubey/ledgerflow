import 'package:drift/drift.dart';

class Budgets extends Table {
  /// Creates the auto-incrementing identifier for each budget.
  IntColumn get id => integer().autoIncrement()();

  /// Stores the category name for the budget.
  TextColumn get category => text().withLength(min: 1, max: 40)();

  /// Stores the budget limit in the smallest currency unit.
  IntColumn get limitMinor => integer()();

  /// Stores the month number covered by the budget.
  IntColumn get month => integer()();

  /// Stores the year covered by the budget.
  IntColumn get year => integer()();

  /// Records when the budget was created.
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Prevents duplicate budgets for the same category and month.
  @override
  List<Set<Column>> get uniqueKeys => [
    {category, month, year},
  ];
}
