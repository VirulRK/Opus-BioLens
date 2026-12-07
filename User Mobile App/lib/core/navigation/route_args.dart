import '../models/doctor_share_model.dart';
import '../models/lab_report_model.dart';

class ReportDetailArgs {
  final LabReportModel report;

  const ReportDetailArgs({required this.report});
}

class SelectReportArgs {
  final List<String> initiallySelectedIds;

  const SelectReportArgs({this.initiallySelectedIds = const []});
}

class DoctorViewArgs {
  final DoctorSharePassModel pass;
  final List<LabReportModel> reports;

  const DoctorViewArgs({required this.pass, required this.reports});
}
