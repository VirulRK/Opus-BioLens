import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class WheelDatePickerWidget extends StatefulWidget {
  final DateTime initialDate;
  final DateTime? minDate;
  final DateTime? maxDate;
  final ValueChanged<DateTime> onDateChanged;
  final double height;

  const WheelDatePickerWidget({
    super.key,
    required this.initialDate,
    required this.onDateChanged,
    this.minDate,
    this.maxDate,
    this.height = 180,
  });

  static int calculateAge(DateTime birthDate, [DateTime? currentDate]) {
    final now = currentDate ?? DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age.clamp(0, 130);
  }

  @override
  State<WheelDatePickerWidget> createState() => _WheelDatePickerWidgetState();
}

class _WheelDatePickerWidgetState extends State<WheelDatePickerWidget> {
  late int _selectedDay;
  late int _selectedMonth; // 1-12
  late int _selectedYear;

  late FixedExtentScrollController _dayController;
  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _yearController;

  static const List<String> _months = [
    "Jan",
    "Feb",
    "Mar",
    "Apr",
    "May",
    "Jun",
    "Jul",
    "Aug",
    "Sep",
    "Oct",
    "Nov",
    "Dec",
  ];

  late final int _startYear;
  late final int _endYear;

  @override
  void initState() {
    super.initState();
    _startYear = widget.minDate?.year ?? 1930;
    _endYear = widget.maxDate?.year ?? (DateTime.now().year + 15);

    _selectedDay = widget.initialDate.day;
    _selectedMonth = widget.initialDate.month;
    _selectedYear = widget.initialDate.year.clamp(_startYear, _endYear);

    _dayController = FixedExtentScrollController(initialItem: _selectedDay - 1);
    _monthController = FixedExtentScrollController(
      initialItem: _selectedMonth - 1,
    );
    _yearController = FixedExtentScrollController(
      initialItem: _selectedYear - _startYear,
    );
  }

  @override
  void dispose() {
    _dayController.dispose();
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  int _daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  void _notifyChange() {
    final maxDays = _daysInMonth(_selectedYear, _selectedMonth);
    if (_selectedDay > maxDays) {
      _selectedDay = maxDays;
      if (_dayController.hasClients) {
        _dayController.jumpToItem(_selectedDay - 1);
      }
    }
    final newDate = DateTime(_selectedYear, _selectedMonth, _selectedDay);
    widget.onDateChanged(newDate);
  }

  @override
  Widget build(BuildContext context) {
    final maxDays = _daysInMonth(_selectedYear, _selectedMonth);

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: BioLensColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BioLensColors.border, width: 1.2),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Middle selected row highlight bar
          Container(
            height: 42,
            decoration: ShapeDecoration(
              color: BioLensColors.mint.withValues(alpha: 0.65),
              shape: BioLensShapes.superellipse(radius: 12),
              shadows: [
                BoxShadow(
                  color: BioLensColors.forest.withValues(alpha: 0.08),
                  blurRadius: 8,
                ),
              ],
            ),
          ),

          // 3 Columns: Day, Month, Year
          Row(
            children: [
              // 1. Day Picker
              Expanded(
                flex: 2,
                child: CupertinoPicker.builder(
                  scrollController: _dayController,
                  itemExtent: 38,
                  selectionOverlay: const SizedBox.shrink(),
                  onSelectedItemChanged: (index) {
                    setState(() {
                      _selectedDay = index + 1;
                    });
                    _notifyChange();
                  },
                  childCount: maxDays,
                  itemBuilder: (context, index) {
                    final day = index + 1;
                    final isSelected = day == _selectedDay;
                    return Center(
                      child: Text(
                        day.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: isSelected ? 17 : 14.5,
                          fontWeight: isSelected
                              ? FontWeight.w900
                              : FontWeight.w600,
                          color: isSelected
                              ? BioLensColors.forest
                              : BioLensColors.textMuted,
                        ),
                      ),
                    );
                  },
                ),
              ),

              Container(width: 1, height: 40, color: BioLensColors.border),

              // 2. Month Picker
              Expanded(
                flex: 3,
                child: CupertinoPicker.builder(
                  scrollController: _monthController,
                  itemExtent: 38,
                  selectionOverlay: const SizedBox.shrink(),
                  onSelectedItemChanged: (index) {
                    setState(() {
                      _selectedMonth = index + 1;
                    });
                    _notifyChange();
                  },
                  childCount: 12,
                  itemBuilder: (context, index) {
                    final isSelected = (index + 1) == _selectedMonth;
                    return Center(
                      child: Text(
                        _months[index],
                        style: TextStyle(
                          fontSize: isSelected ? 17 : 14.5,
                          fontWeight: isSelected
                              ? FontWeight.w900
                              : FontWeight.w600,
                          color: isSelected
                              ? BioLensColors.forest
                              : BioLensColors.textMuted,
                        ),
                      ),
                    );
                  },
                ),
              ),

              Container(width: 1, height: 40, color: BioLensColors.border),

              // 3. Year Picker
              Expanded(
                flex: 3,
                child: CupertinoPicker.builder(
                  scrollController: _yearController,
                  itemExtent: 38,
                  selectionOverlay: const SizedBox.shrink(),
                  onSelectedItemChanged: (index) {
                    setState(() {
                      _selectedYear = _startYear + index;
                    });
                    _notifyChange();
                  },
                  childCount: _endYear - _startYear + 1,
                  itemBuilder: (context, index) {
                    final year = _startYear + index;
                    final isSelected = year == _selectedYear;
                    return Center(
                      child: Text(
                        year.toString(),
                        style: TextStyle(
                          fontSize: isSelected ? 17 : 14.5,
                          fontWeight: isSelected
                              ? FontWeight.w900
                              : FontWeight.w600,
                          color: isSelected
                              ? BioLensColors.forest
                              : BioLensColors.textMuted,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
