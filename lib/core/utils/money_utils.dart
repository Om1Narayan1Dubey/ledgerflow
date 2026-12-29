import 'package:intl/intl.dart';

class MoneyUtils {
  MoneyUtils._();

  /// Converts a major-unit amount, such as rupees, into minor units.
  static int toMinorUnits(double amount) {
    return (amount * 100).round();
  }

  /// Converts a minor-unit amount back into major currency units.
  static double toMajorUnits(int minorUnits) {
    return minorUnits / 100.0;
  }

  /// Formats a minor-unit amount as a currency string.
  static String format(int minorUnits, {String currencyCode = 'INR'}) {
    final double majorAmount = toMajorUnits(minorUnits);

    final NumberFormat formatter = NumberFormat.simpleCurrency(
      name: currencyCode,
      decimalDigits: 2,
    );

    return formatter.format(majorAmount);
  }
}
