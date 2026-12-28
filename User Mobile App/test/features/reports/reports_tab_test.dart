import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/utils/date_utils.dart';
import 'package:biolens/core/widgets/biomarker_range_bar.dart';
import 'package:biolens/core/widgets/trend_line_chart.dart';
import 'package:biolens/features/reports/screens/print_preview_dialog.dart';
import 'package:biolens/features/reports/screens/report_detail_screen.dart';
import 'package:biolens/features/reports/screens/reports_tab.dart';
import 'package:biolens/features/reports/screens/upload_report_modal.dart';

void main() {
  group('Pure unit tests: Models & Date Utils', () {
    test('BiomarkerData parses FastAPI snake_case JSON and enforces single BiomarkerStatus', () {
      final bio = BiomarkerData.fromJson({
        'canonical_key': 'fasting_glucose',
        'loinc_code': '1558-6',
        'name': 'Fasting Blood Glucose',
        'canonical_value': 115.0,
        'canonical_unit': 'mg/dL',
        'ref_min': 70.0,
        'ref_max': 99.0,
        'reference_range': '70 - 99',
        'status': 'high',
      });

      expect(bio.canonicalKey, 'fasting_glucose');
      expect(bio.loincCode, '1558-6');
      expect(bio.value, 115.0);
      expect(bio.unit, 'mg/dL');
      expect(bio.status, BiomarkerStatus.high);
      expect(bio.isHigh, isTrue);
      expect(bio.isLow, isFalse);
      expect(bio.isNormal, isFalse);
    });

    test('LabReportModel parses backend snake_case payload cleanly', () {
      final report = LabReportModel.fromJson({
        'id': '6770a1b2c3d4e5f6a7b8c9d0',
        'profile_id': 'prof_001',
        'title': 'Glycemic Panel',
        'lab_origin': {'lab_name': 'Asiri Health'},
        'test_date': '2026-11-20',
        'source': 'Lab Delivered',
        'abnormal_count': 1,
        'biomarkers': [
          {
            'canonical_key': 'fasting_glucose',
            'name': 'Fasting Glucose',
            'value_numeric': 102,
            'unit': 'mg/dL',
            'ref_min': 70,
            'ref_max': 99,
            'reference_range': '70 - 99',
            'status': 'high',
          },
        ],
        'analysis': {
          'analysis': {
            'summary': 'Slightly elevated fasting glucose.',
            'personalized_suggestions': ['Reduce refined carbs.'],
          },
        },
      });

      expect(report.id, '6770a1b2c3d4e5f6a7b8c9d0');
      expect(report.profileId, 'prof_001');
      expect(report.labName, 'Asiri Health');
      expect(report.date, '2026-11-20');
      expect(report.isLabDelivered, isTrue);
      expect(report.isAiAnalyzed, isTrue);
      expect(report.aiSummaryBullets, ['Reduce refined carbs.']);
    });

    test('parseBioLensDate handles both display and ISO dates', () {
      expect(parseBioLensDate('26 OCT 2026'), DateTime(2026, 10, 26));
      expect(parseBioLensDate('2026-11-20'), DateTime(2026, 11, 20));
      expect(formatShortChartDate(DateTime(2026, 10, 14)), '14 Oct');
    });
  });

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

      await tester.tap(find.text('Needs Attention'));
      await tester.pumpAndSettle();
      expect(appState.reportsFilter.selectedFilter, 'Needs Attention');
    },
  );

  testWidgets(
    'TrendLineChartWidget plots real report history and never mixes Hemoglobin with HbA1c',
    (WidgetTester tester) async {
      final reports = [
        const LabReportModel(
          id: 'R1',
          title: 'Panel 1',
          labName: 'Asiri',
          date: '14 OCT 2026',
          source: 'Lab Delivered',
          abnormalCount: 1,
          totalBiomarkers: 2,
          aiSummaryBullets: [],
          biomarkers: [
            BiomarkerData(
              name: 'Hemoglobin (Hb)',
              value: 14.2,
              unit: 'g/dL',
              refMin: 13.5,
              refMax: 17.5,
              refIntervalText: '13.5 - 17.5',
            ),
            BiomarkerData(
              name: 'HbA1c (Glycated Hemoglobin)',
              value: 5.9,
              unit: '%',
              refMin: 4.0,
              refMax: 5.6,
              refIntervalText: '4.0 - 5.6',
              isHigh: true,
            ),
          ],
        ),
        const LabReportModel(
          id: 'R2',
          title: 'Panel 2',
          labName: 'Asiri',
          date: '26 OCT 2026',
          source: 'Lab Delivered',
          abnormalCount: 0,
          totalBiomarkers: 1,
          aiSummaryBullets: [],
          biomarkers: [
            BiomarkerData(
              name: 'Hemoglobin (Hb)',
              value: 14.8,
              unit: 'g/dL',
              refMin: 13.5,
              refMax: 17.5,
              refIntervalText: '13.5 - 17.5',
            ),
          ],
        ),
      ];

      // HbA1c only has 1 reading -> must NOT pull Hemoglobin (Hb) readings into its graph
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TrendLineChartWidget(
              biomarkerName: 'HbA1c (Glycated Hemoglobin)',
              reports: reports,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('1 reading recorded'), findsOneWidget);

      // Hemoglobin (Hb) has 2 readings (14.2 -> 14.8, +4.2%)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TrendLineChartWidget(
              biomarkerName: 'Hemoglobin (Hb)',
              reports: reports,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('+4.2%', findRichText: true), findsWidgets);
    },
  );

  testWidgets(
    'UploadReportModal validates password form and renders retake state',
    (WidgetTester tester) async {
      final appState = BioLensAppState();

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

      // Submitting empty password triggers Form validator error
      await tester.tap(find.text('Unlock & Process'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please enter the PDF password to unlock this file.'),
        findsOneWidget,
      );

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
    },
  );

  testWidgets(
    'PrintPreviewDialog renders clicked report data (no hardcoding)',
    (WidgetTester tester) async {
      const customReport = LabReportModel(
        id: 'REP-99',
        title: 'Renal Function Panel',
        labName: 'Durdans Hospital Lab',
        date: '19 NOV 2026',
        source: 'Lab Delivered',
        abnormalCount: 0,
        totalBiomarkers: 1,
        aiSummaryBullets: ['Serum Creatinine is optimal at 0.9 mg/dL.'],
        biomarkers: [
          BiomarkerData(
            name: 'Serum Creatinine',
            value: 0.9,
            unit: 'mg/dL',
            refMin: 0.6,
            refMax: 1.3,
            refIntervalText: '0.6 - 1.3',
          ),
        ],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PrintPreviewDialog(report: customReport)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Renal Function Panel'), findsOneWidget);
      expect(find.textContaining('Durdans Hospital Lab'), findsOneWidget);
      expect(find.text('Test Date: 19 NOV 2026'), findsOneWidget);
      expect(
        find.textContaining('Serum Creatinine is optimal at 0.9 mg/dL.'),
        findsOneWidget,
      );
      expect(find.textContaining('Randinu Perera'), findsNothing);
    },
  );

  testWidgets(
    'BiomarkerRangeBar handles tiny widths (< 14px) without crashing',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 8,
              child: BiomarkerRangeBar(
                currentValue: 115,
                refMin: 70,
                refMax: 99,
                isHigh: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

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
