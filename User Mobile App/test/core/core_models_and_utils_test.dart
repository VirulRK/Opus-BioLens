import 'package:biolens/core/models/health_goal_model.dart';
import 'package:biolens/core/models/user_model.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/utils/date_utils.dart';
import 'package:biolens/core/widgets/trend_line_chart.dart'
    show TrendLineChartWidget;
import 'package:biolens/features/home/data/home_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubHomeRepository implements HomeRepository {
  @override
  List<HealthGoalModel> loadInitialGoals() => const [
    HealthGoalModel(
      biomarkerName: '25-OH Vitamin D',
      startValue: 20,
      currentValue: 30,
      targetValue: 40,
      targetDate: 'Mar 2027',
      unit: 'ng/mL',
    ),
  ];

  @override
  List<String> loadInitialPinnedBiomarkers() => const ['25-OH Vitamin D'];

  @override
  List<String> loadInitialTrajectoryBiomarkers() => const ['25-OH Vitamin D'];
}

void main() {
  group('HealthGoalModel.progressFraction', () {
    test('calculates directional progress when lowering a biomarker', () {
      const halfway = HealthGoalModel(
        biomarkerName: 'Fasting Blood Glucose',
        startValue: 126,
        currentValue: 112.5,
        targetValue: 99,
        targetDate: 'Dec 2026',
        unit: 'mg/dL',
      );
      expect(halfway.progressFraction, closeTo(0.5, 0.001));
      expect(halfway.progressPercent, 50);
    });

    test(
      'clamps worsening values to 0% instead of reporting false progress',
      () {
        const worsened = HealthGoalModel(
          biomarkerName: 'Fasting Blood Glucose',
          startValue: 126,
          currentValue: 153,
          targetValue: 99,
          targetDate: 'Dec 2026',
          unit: 'mg/dL',
        );
        expect(worsened.progressFraction, 0.0);
        expect(worsened.progressPercent, 0);
      },
    );

    test('calculates directional progress when raising a biomarker', () {
      const raised = HealthGoalModel(
        biomarkerName: '25-OH Vitamin D',
        startValue: 20,
        currentValue: 35,
        targetValue: 40,
        targetDate: 'Mar 2027',
        unit: 'ng/mL',
      );
      expect(raised.progressFraction, closeTo(0.75, 0.001));
      expect(raised.progressPercent, 75);
    });
  });

  group('UserProfileModel.initials', () {
    test(
      'handles standard, single, blank, and consecutive-space names safely',
      () {
        const standard = UserProfileModel(
          fullName: 'Randinu Perera',
          username: 'randinu',
          password: '',
        );
        const multiSpace = UserProfileModel(
          fullName: 'John   Doe',
          username: 'john',
          password: '',
        );
        const single = UserProfileModel(
          fullName: 'Kamala',
          username: 'kamala',
          password: '',
        );
        const empty = UserProfileModel(
          fullName: '   ',
          username: 'blank',
          password: '',
        );

        expect(standard.initials, 'RP');
        expect(multiSpace.initials, 'JD');
        expect(single.initials, 'K');
        expect(empty.initials, 'BL');
      },
    );
  });

  group('date_utils', () {
    test('parses ISO and BioLens display dates and formats chart labels', () {
      final iso = parseBioLensDate('2026-10-26');
      final display = parseBioLensDate('26 OCT 2026');
      expect(iso, DateTime(2026, 10, 26));
      expect(display, DateTime(2026, 10, 26));
      expect(formatShortChartDate(display!), '26 Oct');
      expect(parseBioLensDate('   '), isNull);
    });
  });

  group('TrendLineChartWidget.matchesBiomarker', () {
    test(
      'matches fasting glucose aliases without conflating PPBS or HbA1c',
      () {
        expect(
          TrendLineChartWidget.matchesBiomarker(
            'Fasting Glucose',
            'Fasting Blood Glucose',
          ),
          isTrue,
        );
        expect(
          TrendLineChartWidget.matchesBiomarker(
            'Fasting Glucose',
            'PPBS Glucose',
          ),
          isFalse,
        );
        expect(
          TrendLineChartWidget.matchesBiomarker(
            'Hemoglobin (Hb)',
            'Glycated Hemoglobin (HbA1c)',
          ),
          isFalse,
        );
      },
    );
  });

  group('BioLensAppState dependency injection', () {
    test('accepts custom injected repositories for isolated testing', () {
      final appState = BioLensAppState(homeRepository: _StubHomeRepository());
      addTearDown(appState.dispose);

      expect(appState.home.goals.single.biomarkerName, '25-OH Vitamin D');
      expect(appState.home.selectedPinnedBiomarker, '25-OH Vitamin D');
    });
  });
}
