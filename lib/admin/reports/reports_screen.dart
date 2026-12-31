import 'package:flutter/material.dart';

class LibraryReport {
  const LibraryReport({
    required this.orderCount,
    required this.borrowedBookCount,
  });

  final int orderCount;
  final int borrowedBookCount;
}

typedef LoadLibraryReport = Future<LibraryReport> Function(String from, String to);

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, this.onLoadReport});

  final LoadLibraryReport? onLoadReport;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

enum _ReportError { disconnected, failed }

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRange? period;
  LibraryReport? report;
  bool loading = false;
  _ReportError? error;

  String tr(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  String dateForApi(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<void> choosePeriod() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
      initialDateRange: period,
    );

    if (!mounted || selected == null) return;

    setState(() {
      period = selected;
      report = null;
      error = null;
    });
  }

  Future<void> loadReport() async {
    final selected = period;
    final load = widget.onLoadReport;

    if (selected == null || loading) return;

    if (load == null) {
      setState(() => error = _ReportError.disconnected);
      return;
    }

    setState(() {
      loading = true;
      report = null;
      error = null;
    });

    try {
      final result = await load(
        dateForApi(selected.start),
        dateForApi(selected.end),
      );
      if (mounted) setState(() => report = result);
    } catch (_) {
      if (mounted) setState(() => error = _ReportError.failed);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget reportCard(String title, int? value, IconData icon) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 240,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.secondary),
              const SizedBox(height: 12),
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                value?.toString() ?? '—',
                style: theme.textTheme.headlineSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = period;
    final dates = MaterialLocalizations.of(context);

    final selectedRange = selected == null
        ? tr('No dates selected', 'لم تُحدّد فترة')
        : '${dates.formatCompactDate(selected.start)} '
        '${tr('to', 'إلى')} ${dates.formatCompactDate(selected.end)}';

    final message = switch (error) {
      _ReportError.disconnected => tr(
        'Connect to the server to load reports.',
        'اتصلي بالخادم لعرض التقارير.',
      ),
      _ReportError.failed => tr(
        'Could not load the reports. Please try again.',
        'تعذّر تحميل التقارير. حاولي مرة أخرى.',
      ),
      null => null,
    };

    return Scaffold(
      appBar: AppBar(title: Text(tr('Reports', 'التقارير'))),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: loading ? null : choosePeriod,
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text(tr('Choose Date Range', 'اختيار الفترة')),
                  ),
                  Text(selectedRange),
                  ElevatedButton(
                    onPressed: selected == null || loading ? null : loadReport,
                    child: Text(
                      loading
                          ? tr('Loading…', 'جارٍ التحميل…')
                          : tr('View Reports', 'عرض التقارير'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (loading) const LinearProgressIndicator(),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(message),
            ),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              reportCard(
                tr('Orders Placed', 'عدد الطلبات'),
                report?.orderCount,
                Icons.receipt_long_outlined,
              ),
              reportCard(
                tr('Books Borrowed', 'عدد الكتب المستعارة'),
                report?.borrowedBookCount,
                Icons.menu_book_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }
}