import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/widgets/trend_line_chart.dart';
import 'package:biolens/features/reports/screens/report_detail_screen.dart';
import 'package:biolens/features/reports/screens/reports_tab.dart';
import 'package:biolens/features/reports/screens/upload_report_modal.dart';

void main() {
  testWidgets(
    'ReportsTab renders seeded reports and syncs ReportsFilterState',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final appState = BioLensAppState();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportsTab(
              reportsStore: appState.reportsStore,
              filterState: appState.reportsFilter,
              onShareWithDoctor: () {},
              onAskAiWithContext: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Medical Reports'), findsOneWidget);
      expect(
        find.text('Comprehensive Metabolic & Lipid Panel'),
        findsOneWidget,
      );
      expect(appState.reportsStore.reports.length, greaterThanOrEqualTo(4));

      // Verify ReportsFilterState is wired as the single source of truth
      await tester.tap(find.text('Needs Attention'));
      await tester.pumpAndSettle();
      expect(appState.reportsFilter.selectedFilter, 'Needs Attention');
    },
  );

  testWidgets(
    'TrendLineChartWidget plots real report history and avoids fake data for single-point biomarkers',
    (WidgetTester tester) async {
      final appState = BioLensAppState();
      final reports = appState.reportsStore.reports;

      // Fasting Glucose appears in 2 seeded reports (108 -> 115, +6.5%)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TrendLineChartWidget(
              biomarkerName: 'Fasting Glucose',
              reports: reports,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fasting Glucose Trajectory'), findsOneWidget);
      expect(find.textContaining('+6.5%', findRichText: true), findsWidgets);

      // TSH appears in only 1 seeded report -> must show insufficient data, not fake glucose data
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TrendLineChartWidget(biomarkerName: 'TSH', reports: reports),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('1 reading recorded'), findsOneWidget);
      expect(find.textContaining('at least 2 reports'), findsOneWidget);
    },
  );

  testWidgets('UploadReportModal supports password prompt and retake states', (
    WidgetTester tester,
  ) async {
    final appState = BioLensAppState();

    // Password-protected PDF state
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UploadReportModal(
            key: const ValueKey('password-modal'),
            reportsStore: appState.reportsStore,
            initialRequirePassword: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unlock Lab PDF'), findsOneWidget);
    expect(find.text('Unlock & Process'), findsOneWidget);

    // Retake required state
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UploadReportModal(
            key: const ValueKey('retake-modal'),
            reportsStore: appState.reportsStore,
            initialRetakeReason: 'Retake required: photo is blurry.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retake Required'), findsOneWidget);
    expect(find.text('Retake required: photo is blurry.'), findsOneWidget);
  });

  testWidgets(
    'ReportDetailScreen displays failed analysis banner and empty biomarkers card',
    (WidgetTester tester) async {
      final appState = BioLensAppState();
      final failedReport = appState.reportsStore.reports.firstWhere(
        (r) => r.hasAiAnalysisFailed,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReportDetailScreen(
            report: failedReport,
            allReports: appState.reportsStore.reports,
            onShareWithDoctor: () {},
            onAskAiWithContext: (_) {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('EXTRACTION / ANALYSIS FAILED'), findsOneWidget);
      expect(
        find.text('No biomarkers extracted for this report'),
        findsOneWidget,
      );
    },
  );
}
