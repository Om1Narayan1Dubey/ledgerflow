import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../core/database/app_database.dart';
import 'analytics_providers.dart';

// Pure offline PDF builder that turns one month's analytics + ledger into an A4 statement
class MonthlyStatementPdf {

  const MonthlyStatementPdf._();


  static final NumberFormat _amountFormatter = NumberFormat('#,##0.00', 'en_US');


  static String buildFilename(DateTime month) {
    final String paddedMonth = month.month.toString().padLeft(2, '0');
    return 'ledgerflow_statement_${month.year}_$paddedMonth.pdf';
  }


  static String _formatPdfMoney(
      int amountMinor,
      String currencyCode, {
        String sign = '',
      }) {
    final double major = amountMinor.abs() / 100;
    return '$sign$currencyCode ${_amountFormatter.format(major)}';
  }

  // Generates the complete multi-page PDF document and returns its raw bytes
  static Future<Uint8List> build({
    required MonthlyAnalyticsSnapshot snapshot,
    required List<Transaction> monthTransactions,
    required Map<int, String> accountNames,
    required String baseCurrency,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
  }) async {
    final String monthLabel = DateFormat.yMMMM().format(snapshot.month);
    final String generatedLabel = DateFormat.yMMMd().format(DateTime.now());


    final pw.Document doc = pw.Document(
      title: 'LedgerFlow Statement - $monthLabel',
      author: 'LedgerFlow',
    );


    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
        footer: (pw.Context context) => _buildFooter(context, generatedLabel),
        build: (pw.Context context) => <pw.Widget>[

          _buildHeader(monthLabel, generatedLabel, baseCurrency),
          pw.SizedBox(height: 18),


          _buildKpiRow(snapshot, baseCurrency),
          pw.SizedBox(height: 22),


          _buildSectionTitle('Spending by Category'),
          pw.SizedBox(height: 8),
          _buildCategorySection(snapshot.categoryBreakdown, baseCurrency),
          pw.SizedBox(height: 22),


          _buildSectionTitle(
            'Transactions ($monthLabel - ${monthTransactions.length} entries)',
          ),
          pw.SizedBox(height: 8),
          _buildTransactionsSection(
            monthTransactions,
            accountNames,
            baseCurrency,
          ),
        ],
      ),
    );


    return doc.save();
  }

  // Draws the top statement masthead with app branding and reporting period
  static pw.Widget _buildHeader(
      String monthLabel,
      String generatedLabel,
      String baseCurrency,
      ) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColor.fromInt(0xFF1E293B), width: 1.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'LEDGERFLOW',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: const PdfColor.fromInt(0xFF0F172A),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Monthly Financial Statement',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                monthLabel,
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: const PdfColor.fromInt(0xFF0F172A),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Base: $baseCurrency | Generated $generatedLabel',
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Draws four equal-width KPI boxes summarizing the month at a glance
  static pw.Widget _buildKpiRow(
      MonthlyAnalyticsSnapshot snapshot,
      String baseCurrency,
      ) {
    const PdfColor incomeColor = PdfColor.fromInt(0xFF15803D);
    const PdfColor expenseColor = PdfColor.fromInt(0xFFB91C1C);

    final int netMinor = snapshot.netCashflowMinor;
    final String netSign = netMinor > 0 ? '+' : (netMinor < 0 ? '-' : '');
    final PdfColor netColor = netMinor > 0
        ? incomeColor
        : (netMinor < 0 ? expenseColor : PdfColors.grey900);

    final String savingsText = snapshot.savingsRatePercent == null
        ? 'N/A'
        : '${snapshot.savingsRatePercent!.toStringAsFixed(1)}%';

    return pw.Row(
      children: [
        pw.Expanded(
          child: _buildKpiBox(
            label: 'Total Income',
            value: _formatPdfMoney(snapshot.totalIncomeMinor, baseCurrency),
            valueColor: incomeColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildKpiBox(
            label: 'Total Expenses',
            value: _formatPdfMoney(snapshot.totalExpenseMinor, baseCurrency),
            valueColor: expenseColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildKpiBox(
            label: 'Net Cashflow',
            value: _formatPdfMoney(netMinor, baseCurrency, sign: netSign),
            valueColor: netColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildKpiBox(
            label: 'Savings Rate',
            value: savingsText,
            valueColor: const PdfColor.fromInt(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  // Reusable bordered card for a single KPI number
  static pw.Widget _buildKpiBox({
    required String label,
    required String value,
    required PdfColor valueColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFF8FAFC),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  // Clean heading placed above each statement table
  static pw.Widget _buildSectionTitle(String title) {
    return pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
        color: const PdfColor.fromInt(0xFF0F172A),
      ),
    );
  }

  // Renders the ranked category breakdown table (or an empty note if no expenses exist)
  static pw.Widget _buildCategorySection(
      List<CategorySpend> breakdown,
      String baseCurrency,
      ) {
    if (breakdown.isEmpty) {
      return pw.Text(
        'No expenses recorded for this month.',
        style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
      );
    }

    final List<List<String>> rows = breakdown.map((CategorySpend item) {
      final String percent = '${(item.shareRatio * 100).toStringAsFixed(1)}%';
      final String amount = _formatPdfMoney(item.amountMinor, baseCurrency);
      return <String>[item.category, percent, amount];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: const <String>['Category', 'Share', 'Amount'],
      data: rows,
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFF1E293B),
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      oddRowDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFF8FAFC),
      ),
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      cellAlignments: const <int, pw.Alignment>{
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerRight,
        2: pw.Alignment.centerRight,
      },
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(3),
        1: pw.FlexColumnWidth(1),
        2: pw.FlexColumnWidth(2),
      },
    );
  }

  // Renders the full itemized monthly ledger (shows original foreign currency when converted)
  static pw.Widget _buildTransactionsSection(
      List<Transaction> transactions,
      Map<int, String> accountNames,
      String baseCurrency,
      ) {
    if (transactions.isEmpty) {
      return pw.Text(
        'No transactions recorded for this month.',
        style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
      );
    }

    final DateFormat dateFormatter = DateFormat('dd MMM yyyy');

    final List<List<String>> rows = transactions.map((Transaction tx) {
      final bool isIncome = tx.type == 'income';
      final String sign = isIncome ? '+' : '-';
      final String baseAmount = _formatPdfMoney(
        tx.baseAmountMinor,
        baseCurrency,
        sign: sign,
      );


      final String amountCell = tx.originalCurrency == baseCurrency
          ? baseAmount
          : '$baseAmount (${_formatPdfMoney(tx.originalAmountMinor, tx.originalCurrency)})';

      return <String>[
        dateFormatter.format(tx.transactionDate),
        tx.category,
        accountNames[tx.accountId] ?? 'Account',
        tx.note?.trim().isNotEmpty == true ? tx.note!.trim() : '-',
        amountCell,
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: const <String>['Date', 'Category', 'Account', 'Note', 'Amount'],
      data: rows,
      headerStyle: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFF1E293B),
      ),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      oddRowDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFF8FAFC),
      ),
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      cellAlignments: const <int, pw.Alignment>{
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.centerLeft,
        4: pw.Alignment.centerRight,
      },
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(1.5),
        1: pw.FlexColumnWidth(1.5),
        2: pw.FlexColumnWidth(1.7),
        3: pw.FlexColumnWidth(2.3),
        4: pw.FlexColumnWidth(2.4),
      },
    );
  }

  // Draws a subtle page footer with page numbers ("Page 1 of 2") at the bottom of every page
  static pw.Widget _buildFooter(pw.Context context, String generatedLabel) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'LedgerFlow Statement - Generated $generatedLabel',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }
}