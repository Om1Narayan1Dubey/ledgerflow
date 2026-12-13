import 'package:intl/intl.dart';

class MoneyUtils {
  MoneyUtils._();

  static int toMinorUnits(double amount) {
    return (amount * 100).round();
  }

  static double toMajorUnits(int minorUnits) {
    return minorUnits / 100.0;
  }

  static String format(int minorUnits, {String currencyCode = 'INR'}) {
    final double majorAmount = toMajorUnits(minorUnits);

    final NumberFormat formatter = NumberFormat.simpleCurrency(
      name: currencyCode,
      decimalDigits: 2,
    );

    return formatter.format(majorAmount);
  }
}
