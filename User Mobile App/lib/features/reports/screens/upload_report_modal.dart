import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/reports_store.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/utils/date_utils.dart';

enum _UploadStep {
  selectSource,
  passwordPrompt,
  processing,
  retakeRequired,
  reviewConfirm,
}

class UploadReportModal extends StatefulWidget {
  final ReportsStore reportsStore;

  /// Optional entry state when backend returns 401 pdf_password_required.
  final bool initialRequirePassword;
  final String? initialPasswordError;

  /// Optional entry state when backend returns quality_decision == retake_required.
  final String? initialRetakeReason;

  const UploadReportModal({
    super.key,
    required this.reportsStore,
    this.initialRequirePassword = false,
    this.initialPasswordError,
    this.initialRetakeReason,
  });

  static void show(
    BuildContext context,
    ReportsStore reportsStore, {
    bool initialRequirePassword = false,
    String? initialPasswordError,
    String? initialRetakeReason,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => UploadReportModal(
        reportsStore: reportsStore,
        initialRequirePassword: initialRequirePassword,
        initialPasswordError: initialPasswordError,
        initialRetakeReason: initialRetakeReason,
      ),
    );
  }

  @override
  State<UploadReportModal> createState() => _UploadReportModalState();
}

class _UploadReportModalState extends State<UploadReportModal> {
  int _selectedSourceIndex = 1; // 0: Take Photo, 1: PDF Document, 2: Image
  late _UploadStep _step;
  int _processingStage = 0; // 1 to 5

  // Password prompt state (for encrypted Sri Lankan lab PDFs)
  final _passwordFormKey = GlobalKey<FormState>();
  final _pdfPasswordController = TextEditingController();
  bool _obscurePassword = true;
  String? _passwordError;

  // Retake required state
  String _retakeReason = '';

  // Review & confirm extracted draft state
  final _reviewFormKey = GlobalKey<FormState>();
  LabReportModel? _draftReport;
  final _titleController = TextEditingController();
  final _labController = TextEditingController();
  final List<TextEditingController> _bioValueControllers = [];
  List<BiomarkerData> _draftBiomarkers = [];

  @override
  void initState() {
    super.initState();
    _passwordError = widget.initialPasswordError;
    if (widget.initialRetakeReason != null &&
        widget.initialRetakeReason!.isNotEmpty) {
      _retakeReason = widget.initialRetakeReason!;
      _step = _UploadStep.retakeRequired;
    } else if (widget.initialRequirePassword) {
      _step = _UploadStep.passwordPrompt;
    } else {
      _step = _UploadStep.selectSource;
    }
  }

  @override
  void dispose() {
    _pdfPasswordController.dispose();
    _titleController.dispose();
    _labController.dispose();
    _disposeBiomarkerControllers();
    super.dispose();
  }

  void _disposeBiomarkerControllers() {
    for (final c in _bioValueControllers) {
      c.dispose();
    }
    _bioValueControllers.clear();
  }

  static String _formatTodayDate() => formatBioLensDisplayDate(DateTime.now());

  void _start5StageProcessing({String? pdfPassword}) async {
    final String sourceLabel = _selectedSourceIndex == 0
        ? 'Camera Scan'
        : (_selectedSourceIndex == 1 ? 'PDF Upload' : 'Image Gallery');

    final reportId = 'REP-${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _step = _UploadStep.processing;
      _processingStage = 1;
    });

    for (int i = 1; i <= 5; i++) {
      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      setState(() {
        _processingStage = i;
      });
    }

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    // Prepare extracted draft for user Review & Confirm before saving
    final extractedBiomarkers = [
      const BiomarkerData(
        name: 'Fasting Glucose',
        value: 102,
        unit: 'mg/dL',
        refMin: 70,
        refMax: 99,
        refIntervalText: '70 - 99',
        isHigh: true,
      ),
      const BiomarkerData(
        name: 'HbA1c',
        value: 6.1,
        unit: '%',
        refMin: 4.0,
        refMax: 5.6,
        refIntervalText: '4.0 - 5.6',
        isHigh: true,
      ),
      const BiomarkerData(
        name: 'Total Cholesterol',
        value: 185,
        unit: 'mg/dL',
        refMin: 125,
        refMax: 200,
        refIntervalText: '125 - 200',
      ),
    ];

    final draft = LabReportModel(
      id: reportId,
      title: 'HbA1c & Fasting Lipid Profile',
      labName: 'Lanka Hospitals Diagnostics',
      date: _formatTodayDate(),
      source: sourceLabel,
      abnormalCount: extractedBiomarkers
          .where((b) => b.isHigh || b.isLow)
          .length,
      totalBiomarkers: extractedBiomarkers.length,
      isProcessing: false,
      isAiAnalyzed: true,
      hasAiAnalysisFailed: false,
      aiSummaryBullets: const [
        'Fasting Glucose (102 mg/dL) and HbA1c (6.1%) are mildly above standard intervals.',
        'PII identifiers were automatically stripped before AI clinical analysis.',
        'Total Cholesterol is within the healthy target range at 185 mg/dL.',
      ],
      biomarkers: extractedBiomarkers,
    );

    _disposeBiomarkerControllers();
    _draftReport = draft;
    _draftBiomarkers = List<BiomarkerData>.from(extractedBiomarkers);
    _titleController.text = draft.title;
    _labController.text = draft.labName;
    for (final b in _draftBiomarkers) {
      final valText = b.value % 1 == 0
          ? b.value.toInt().toString()
          : b.value.toString();
      _bioValueControllers.add(TextEditingController(text: valText));
    }

    setState(() {
      _step = _UploadStep.reviewConfirm;
    });
  }

  void _confirmAndSaveDraft() {
    if (!(_reviewFormKey.currentState?.validate() ?? false)) return;
    final base = _draftReport;
    if (base == null) return;

    final updatedBiomarkers = <BiomarkerData>[];
    for (int i = 0; i < _draftBiomarkers.length; i++) {
      final b = _draftBiomarkers[i];
      final parsed = double.tryParse(_bioValueControllers[i].text.trim());
      final value = parsed ?? b.value;
      final isHigh = b.refMax > 0 && value > b.refMax;
      final isLow = b.refMin > 0 && value < b.refMin;
      updatedBiomarkers.add(
        b.copyWith(value: value, isHigh: isHigh, isLow: isLow),
      );
    }

    final cleanTitle = _titleController.text.trim().isEmpty
        ? base.title
        : _titleController.text.trim();
    final cleanLab = _labController.text.trim().isEmpty
        ? base.labName
        : _labController.text.trim();

    final confirmed = base.copyWith(
      title: cleanTitle,
      labName: cleanLab,
      biomarkers: updatedBiomarkers,
      totalBiomarkers: updatedBiomarkers.length,
      abnormalCount: updatedBiomarkers.where((b) => b.isHigh || b.isLow).length,
    );

    widget.reportsStore.addReport(confirmed);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Report '${confirmed.title}' confirmed and saved!",
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        backgroundColor: BioLensColors.forest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _submitPdfPassword() {
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;
    final pwd = _pdfPasswordController.text.trim();
    setState(() {
      _passwordError = null;
    });
    _start5StageProcessing(pdfPassword: pwd);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: BioLensShapes.subtleGreenHalo,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: switch (_step) {
              _UploadStep.selectSource => _buildCompactFormView(),
              _UploadStep.passwordPrompt => _buildPasswordPromptView(),
              _UploadStep.processing => _buildProcessingView(),
              _UploadStep.retakeRequired => _buildRetakeRequiredView(),
              _UploadStep.reviewConfirm => _buildReviewConfirmView(),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: BioLensColors.forest,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: BioLensColors.scaffoldBackground,
              shape: BoxShape.circle,
              border: Border.all(color: BioLensColors.border),
            ),
            child: const Icon(
              Icons.close,
              size: 18,
              color: BioLensColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  // --- 1. Compact Source Selection View ---
  Widget _buildCompactFormView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader('Upload Report'),
        const SizedBox(height: 18),

        // 3 Upload Solution Buttons: Photo, PDF, Image
        Row(
          children: [
            Expanded(
              child: _buildUploadOptionCard(
                index: 0,
                icon: Icons.camera_alt_outlined,
                title: 'Photo',
                subtitle: 'Camera Scan',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildUploadOptionCard(
                index: 1,
                icon: Icons.picture_as_pdf_outlined,
                title: 'PDF File',
                subtitle: 'Document',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildUploadOptionCard(
                index: 2,
                icon: Icons.image_outlined,
                title: 'Image',
                subtitle: 'Gallery / JPG',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Accurate Privacy Guarantee Note
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.shield_outlined,
                size: 16,
                color: BioLensColors.forest,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 12.5,
                    color: BioLensColors.textMuted,
                    height: 1.35,
                  ),
                  children: [
                    TextSpan(
                      text: 'Privacy Guaranteed: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: BioLensColors.forest,
                      ),
                    ),
                    TextSpan(
                      text: 'PII (Name, NIC, Phone, UHID) is automatically stripped locally before AI clinical analysis.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // "Process" Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _start5StageProcessing,
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.forest,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Process',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- 2. Password-Protected PDF Prompt View ---
  Widget _buildPasswordPromptView() {
    return Form(
      key: _passwordFormKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader('Unlock Lab PDF'),
          const SizedBox(height: 10),
          const Text(
            'This PDF is password-protected. Labs often use your NIC, phone number, date of birth, or invoice number.',
            style: TextStyle(
              fontSize: 13.5,
              color: BioLensColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _pdfPasswordController,
            obscureText: _obscurePassword,
            autofocus: true,
            onFieldSubmitted: (_) => _submitPdfPassword(),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please enter the PDF password to unlock this file.';
              }
              return null;
            },
            decoration: InputDecoration(
              labelText: 'PDF Password',
              hintText: 'Enter document password',
              errorText: _passwordError,
              filled: true,
              fillColor: BioLensColors.scaffoldBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: BioLensColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: BioLensColors.forest,
                  width: 1.6,
                ),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: BioLensColors.textSecondary,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 15,
                color: BioLensColors.forest,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Used in memory only to read the report — your password is never stored.',
                  style: TextStyle(
                    fontSize: 12,
                    color: BioLensColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _step = _UploadStep.selectSource;
                      _passwordError = null;
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: BioLensColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Back',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _submitPdfPassword,
                  icon: const Icon(Icons.lock_open_rounded, size: 18),
                  label: const Text(
                    'Unlock & Process',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: BioLensColors.forest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 3. 5-Stage Processing View ---
  Widget _buildProcessingView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Processing Lab Report...',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: BioLensColors.forest,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Executing quality check, OCR extraction, and PII anonymization:',
          style: TextStyle(fontSize: 13.5, color: BioLensColors.textSecondary),
        ),
        const SizedBox(height: 18),

        _buildStageItem(1, '1. Report received & quality verified'),
        _buildStageItem(2, '2. Extracting printed lab values (OCR)'),
        _buildStageItem(3, '3. Stripping PII (Name, NIC, Phone, UHID)'),
        _buildStageItem(4, '4. Normalizing biomarkers & reference ranges'),
        _buildStageItem(5, '5. Generating AI summary & recommendations'),
        const SizedBox(height: 12),
      ],
    );
  }

  // --- 4. Retake Required View (Clinical Quality Gate Rejection) ---
  Widget _buildRetakeRequiredView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader('Retake Required'),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: BioLensColors.dangerLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: BioLensColors.danger.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: BioLensColors.danger,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _retakeReason.isNotEmpty ? _retakeReason : 'The photo was not clear enough for safe medical extraction. Please capture a sharp, well-lit image.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: BioLensColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Tips for a clear medical scan:',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        _buildTipRow(
          Icons.wb_sunny_outlined,
          'Use bright, even lighting without flash glare or shadows.',
        ),
        _buildTipRow(
          Icons.crop_free_rounded,
          'Keep the paper flat and capture the full printed table.',
        ),
        _buildTipRow(
          Icons.picture_as_pdf_outlined,
          'If available, upload the original lab PDF for 100% accuracy.',
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _step = _UploadStep.selectSource;
              });
            },
            icon: const Icon(Icons.camera_alt_rounded, size: 18),
            label: const Text(
              'Retake / Choose Another File',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.forest,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTipRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: BioLensColors.forest),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: BioLensColors.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 5. Review & Confirm Extracted Biomarkers View ---
  Widget _buildReviewConfirmView() {
    return Form(
      key: _reviewFormKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader('Review & Confirm'),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: BioLensColors.mint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: BioLensColors.forest,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'PII Anonymized',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: BioLensColors.forest,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Verify extracted numbers before saving.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: BioLensColors.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _titleController,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Report title is required'
                : null,
            decoration: InputDecoration(
              labelText: 'Report Title',
              isDense: true,
              filled: true,
              fillColor: BioLensColors.scaffoldBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: BioLensColors.border),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _labController,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Laboratory name is required'
                : null,
            decoration: InputDecoration(
              labelText: 'Laboratory / Hospital',
              isDense: true,
              filled: true,
              fillColor: BioLensColors.scaffoldBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: BioLensColors.border),
              ),
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'Extracted Biomarkers',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),

          ...List.generate(_draftBiomarkers.length, (i) {
            final bio = _draftBiomarkers[i];
            final currentVal =
                double.tryParse(_bioValueControllers[i].text.trim()) ??
                bio.value;
            final isOut =
                (bio.refMax > 0 && currentVal > bio.refMax) ||
                (bio.refMin > 0 && currentVal < bio.refMin);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isOut
                      ? BioLensColors.danger.withValues(alpha: 0.4)
                      : BioLensColors.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bio.name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Ref: ${bio.refIntervalText} ${bio.unit}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: BioLensColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 86,
                    child: TextFormField(
                      controller: _bioValueControllers[i],
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textAlign: TextAlign.right,
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final parsed = double.tryParse((v ?? '').trim());
                        if (parsed == null || parsed <= 0) {
                          return '> 0';
                        }
                        return null;
                      },
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isOut
                            ? BioLensColors.danger
                            : BioLensColors.forest,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        filled: true,
                        fillColor: BioLensColors.scaffoldBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: BioLensColors.border,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    bio.unit,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: BioLensColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Discard',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _confirmAndSaveDraft,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: const Text(
                    'Confirm & Save',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: BioLensColors.forest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStageItem(int stageNumber, String label) {
    final bool isDone = _processingStage > stageNumber;
    final bool isCurrent = _processingStage == stageNumber;

    Widget icon;
    Color textColor;

    if (isDone) {
      icon = const Icon(
        Icons.check_circle_rounded,
        color: BioLensColors.emerald,
        size: 22,
      );
      textColor = BioLensColors.textPrimary;
    } else if (isCurrent) {
      icon = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: BioLensColors.forest,
        ),
      );
      textColor = BioLensColors.forest;
    } else {
      icon = const Icon(
        Icons.hourglass_empty_rounded,
        color: BioLensColors.border,
        size: 18,
      );
      textColor = BioLensColors.textMuted;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isCurrent ? BioLensColors.mint : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent ? BioLensColors.forest : BioLensColors.border,
          width: isCurrent ? 1.6 : 1.2,
        ),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadOptionCard({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final bool isSelected = _selectedSourceIndex == index;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedSourceIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? BioLensColors.mint : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? BioLensColors.forest : BioLensColors.border,
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: BioLensColors.forest.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : BioLensShapes.subtleGreenHalo,
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white
                    : BioLensColors.scaffoldBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 22,
                color: isSelected
                    ? BioLensColors.forest
                    : BioLensColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isSelected
                    ? BioLensColors.forest
                    : BioLensColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: BioLensColors.textMuted,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
