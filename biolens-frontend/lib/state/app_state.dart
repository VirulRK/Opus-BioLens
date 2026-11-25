import 'package:flutter/material.dart';

import '../models/biolens_models.dart';

class BioLensAppState extends ChangeNotifier {
  // --- User Profile & Authentication ---
  final List<UserProfileModel> _registeredAccounts = [
    UserProfileModel(
      fullName: "Randinu Perera",
      username: "randinu",
      password: "password123",
      email: "randinu@example.com",
      age: "28",
      gender: "Male",
      weight: "68",
      profileImage: null,
    ),
  ];

  late UserProfileModel _currentUser = _registeredAccounts.first;
  UserProfileModel get currentUser => _currentUser;

  String get userName => _currentUser.fullName;
  String get userEmail => _currentUser.email;

  /// Authenticate an existing account with username and password.
  /// Returns null on success, or an error message describing the failure.
  String? loginUser({required String username, required String password}) {
    final cleanUser = username.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanUser.isEmpty) {
      return "Please enter your username.";
    }
    if (cleanPass.isEmpty) {
      return "Please enter your password.";
    }

    final accountIndex = _registeredAccounts.indexWhere(
      (acc) =>
          acc.username.toLowerCase() == cleanUser ||
          acc.fullName.toLowerCase() == cleanUser,
    );

    if (accountIndex == -1) {
      return "Account does not exist. Please check your username or sign up.";
    }

    final account = _registeredAccounts[accountIndex];
    if (account.password != cleanPass) {
      return "Incorrect password. Please try again.";
    }

    _currentUser = account;
    _switchedProfile = null;
    _currentTab = 0;
    notifyListeners();
    return null;
  }

  /// Register a brand new account and log them in immediately.
  /// Returns null on success, or an error message describing the failure.
  String? registerUser({
    required String fullName,
    required String username,
    required String password,
    String? age,
    String? gender,
    String? weight,
    String? profileImage,
  }) {
    final cleanName = fullName.trim();
    final cleanUser = username.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanName.isEmpty) {
      return "Please enter your full name.";
    }
    if (cleanUser.isEmpty) {
      return "Please enter a username.";
    }
    if (cleanPass.isEmpty) {
      return "Please enter a password.";
    }
    if (cleanPass.length < 4) {
      return "Password must be at least 4 characters long.";
    }

    final exists = _registeredAccounts.any(
      (acc) => acc.username.toLowerCase() == cleanUser,
    );
    if (exists) {
      return "Username '$username' is already registered. Please log in or choose another.";
    }

    final newAccount = UserProfileModel(
      fullName: cleanName,
      username: username.trim(),
      password: cleanPass,
      email: "${cleanUser.replaceAll(' ', '')}@example.com",
      age: age?.trim().isNotEmpty == true ? age!.trim() : "25",
      gender: gender?.trim().isNotEmpty == true
          ? gender!.trim()
          : "Not Specified",
      weight: weight?.trim().isNotEmpty == true ? weight!.trim() : "65",
      profileImage: profileImage,
    );

    _registeredAccounts.add(newAccount);
    _currentUser = newAccount;
    _switchedProfile = null;
    _currentTab = 0;
    notifyListeners();
    return null;
  }

  void updateProfileImage(String? image) {
    _currentUser.profileImage = image;
    notifyListeners();
  }

  void updateUserName(String name) {
    _currentUser.fullName = name;
    notifyListeners();
  }

  void logout() {
    _switchedProfile = null;
    _currentTab = 0;
    notifyListeners();
  }

  // --- Navigation ---
  int _currentTab = 0;
  int get currentTab => _currentTab;

  void setTab(int index, {String? chatContext}) {
    _currentTab = index;
    if (chatContext != null) {
      _chatContextReport = chatContext;
    }
    notifyListeners();
  }

  // --- Profile Switching Context ---
  FamilyProfileModel? _switchedProfile;
  FamilyProfileModel? get switchedProfile => _switchedProfile;

  bool get isSwitchedMode => _switchedProfile != null;
  bool get isViewOnlyMode => _switchedProfile?.role == AccessRole.viewOnly;
  bool get isPrivilegedMode => _switchedProfile?.role == AccessRole.privileged;
  bool get isDependentMode => _switchedProfile?.role == AccessRole.dependent;

  void switchProfile(FamilyProfileModel profile) {
    _switchedProfile = profile;
    notifyListeners();
  }

  void switchBackToSelf() {
    _switchedProfile = null;
    notifyListeners();
  }

  // --- Health Goal & Longitudinal Trends ---
  final HealthGoalModel _goal = HealthGoalModel(
    biomarkerName: "Fasting Blood Glucose",
    startValue: 126.0,
    currentValue: 115.0,
    targetValue: 99.0,
    targetDate: "Dec 2026",
    unit: "mg/dL",
  );
  HealthGoalModel get goal => _goal;

  void updateGoal(double targetVal, String targetDate) {
    _goal.targetValue = targetVal;
    _goal.targetDate = targetDate;
    notifyListeners();
  }

  String _selectedPinnedBiomarker = "Fasting Blood Glucose";
  String get selectedPinnedBiomarker => _selectedPinnedBiomarker;

  void setPinnedBiomarker(String name) {
    _selectedPinnedBiomarker = name;
    notifyListeners();
  }

  // --- Reports ---
  final List<LabReportModel> _reports = [
    LabReportModel(
      id: "REP-01",
      title: "Comprehensive Metabolic & Lipid Panel",
      labName: "Asiri Health Laboratories",
      date: "14 OCT 2026",
      source: "Lab Delivered",
      abnormalCount: 2,
      totalBiomarkers: 6,
      aiSummaryBullets: [
        "Most of your organ function and blood count markers are healthy and within the laboratory reference intervals.",
        "Your Fasting Blood Glucose (115 mg/dL) and LDL Cholesterol (142 mg/dL) are moderately above the standard reference range.",
        "Compared with your June and August 2026 reports, Fasting Glucose shows a gradual upward trend that responds well to early dietary and activity adjustments.",
        "Mildly elevated fasting glucose (100–125 mg/dL) can sometimes be associated with reduced insulin sensitivity, high-glycemic evening meals, or recent stress.",
      ],
      biomarkers: [
        BiomarkerData(
          name: "Fasting Glucose",
          value: 115,
          unit: "mg/dL",
          refMin: 70,
          refMax: 99,
          refIntervalText: "70 - 99",
          isHigh: true,
        ),
        BiomarkerData(
          name: "LDL Cholesterol",
          value: 142,
          unit: "mg/dL",
          refMin: 0,
          refMax: 129,
          refIntervalText: "0 - 129",
          isHigh: true,
        ),
        BiomarkerData(
          name: "HDL Cholesterol",
          value: 52,
          unit: "mg/dL",
          refMin: 40,
          refMax: 90,
          refIntervalText: "40 - 90",
        ),
        BiomarkerData(
          name: "Triglycerides",
          value: 128,
          unit: "mg/dL",
          refMin: 40,
          refMax: 149,
          refIntervalText: "40 - 149",
        ),
        BiomarkerData(
          name: "Hemoglobin (Hb)",
          value: 14.8,
          unit: "g/dL",
          refMin: 13.5,
          refMax: 17.5,
          refIntervalText: "13.5 - 17.5",
        ),
        BiomarkerData(
          name: "25-OH Vitamin D",
          value: 34,
          unit: "ng/mL",
          refMin: 30,
          refMax: 100,
          refIntervalText: "30 - 100",
        ),
      ],
    ),
    LabReportModel(
      id: "REP-02",
      title: "Fasting Blood Glucose & Full Blood Count",
      labName: "Nawaloka Metropolis Laboratory",
      date: "20 AUG 2026",
      source: "Manual Upload",
      abnormalCount: 1,
      totalBiomarkers: 5,
      aiSummaryBullets: [
        "Fasting blood glucose measured at 108 mg/dL, slightly elevated compared to normal baseline.",
        "Platelet and red cell indices are completely healthy.",
      ],
      biomarkers: [
        BiomarkerData(
          name: "Fasting Glucose",
          value: 108,
          unit: "mg/dL",
          refMin: 70,
          refMax: 99,
          refIntervalText: "70 - 99",
          isHigh: true,
        ),
        BiomarkerData(
          name: "Hemoglobin (Hb)",
          value: 14.6,
          unit: "g/dL",
          refMin: 13.5,
          refMax: 17.5,
          refIntervalText: "13.5 - 17.5",
        ),
        BiomarkerData(
          name: "Platelets",
          value: 240,
          unit: "10^3/uL",
          refMin: 150,
          refMax: 450,
          refIntervalText: "150 - 450",
        ),
      ],
    ),
    LabReportModel(
      id: "REP-03",
      title: "Routine Thyroid & Liver Function Panel",
      labName: "Durdans Hospital Laboratory",
      date: "18 JUN 2026",
      source: "Lab Delivered",
      abnormalCount: 0,
      totalBiomarkers: 5,
      aiSummaryBullets: [
        "All 5 biomarkers within normal laboratory thresholds.",
        "Thyroid stimulating hormone (TSH) and liver enzymes show optimal stability.",
      ],
      biomarkers: [
        BiomarkerData(
          name: "TSH",
          value: 2.1,
          unit: "uIU/mL",
          refMin: 0.4,
          refMax: 4.2,
          refIntervalText: "0.4 - 4.2",
        ),
        BiomarkerData(
          name: "ALT (SGPT)",
          value: 28,
          unit: "U/L",
          refMin: 7,
          refMax: 56,
          refIntervalText: "7 - 56",
        ),
      ],
    ),
  ];

  List<LabReportModel> get reports => _reports;

  void addReport(LabReportModel report) {
    _reports.insert(0, report);
    notifyListeners();
  }

  // --- AI Chat ---
  String? _chatContextReport = "Metabolic & Lipid Panel (14 Oct 2026)";
  String? get chatContextReport => _chatContextReport;

  void setChatContext(String? context) {
    _chatContextReport = context;
    notifyListeners();
  }

  final List<ChatMessageModel> _chatMessages = [
    ChatMessageModel(
      isUser: true,
      text: "What changed between my August and October reports, and what Sri Lankan meals can help?",
      contextReport: "Metabolic & Lipid Panel (14 Oct 2026)",
    ),
    ChatMessageModel(
      isUser: false,
      text: "Comparing your August 2026 and October 2026 reports:",
      comparisonBullets: [
        "Fasting Glucose: Increased from 108 -> 115 mg/dL (+6.5%).",
        "Triglycerides: Improved from 135 -> 128 mg/dL (Normal).",
      ],
      mealTip: "Choose red nadu rice, kurakkan, gotukola mallum, and dhal while limiting deep-fried short eats.",
      hasDisclaimer: true,
    ),
  ];

  List<ChatMessageModel> get chatMessages => _chatMessages;

  void sendChatMessage(String text) {
    _chatMessages.add(
      ChatMessageModel(
        isUser: true,
        text: text,
        contextReport: _chatContextReport,
      ),
    );

    // Simulated medical AI response
    _chatMessages.add(
      ChatMessageModel(
        isUser: false,
        text: "Based on your BioLens health records:",
        comparisonBullets: [
          "Your latest Fasting Blood Glucose (115 mg/dL) remains above the 99 mg/dL target.",
          "Consistent aerobic activity (30 min brisk walk) enhances insulin receptor sensitivity.",
        ],
        mealTip: "Incorporate local cinnamon water, moringa leaves, and fresh vegetable curries cooked with tempered spices rather than thick coconut cream.",
        hasDisclaimer: true,
      ),
    );
    notifyListeners();
  }

  // --- Doctor Share Passes ---
  final List<DoctorSharePassModel> _doctorPasses = [
    DoctorSharePassModel(
      id: "PASS-01",
      token: "TOKEN #BL-84A-992",
      reportsCount: 2,
      expiryText: "Expires in 24 Hours",
      timeRemaining: "Active — 42 mins remaining",
      isRevoked: false,
    ),
  ];

  List<DoctorSharePassModel> get doctorPasses => _doctorPasses;

  void generateDoctorPass(int reportsCount, String duration) {
    final tokenNumber = (100 + _doctorPasses.length * 15);
    final newPass = DoctorSharePassModel(
      id: "PASS-0${_doctorPasses.length + 1}",
      token: "TOKEN #BL-$tokenNumber-771",
      reportsCount: reportsCount,
      expiryText: "Expires in $duration",
      timeRemaining: "Active — $duration remaining",
    );
    _doctorPasses.insert(0, newPass);
    notifyListeners();
  }

  void revokeDoctorPass(String id) {
    final index = _doctorPasses.indexWhere((p) => p.id == id);
    if (index != -1) {
      _doctorPasses[index].isRevoked = true;
      notifyListeners();
    }
  }

  // --- Family Profiles ---
  final List<FamilyProfileModel> _familyProfiles = [
    FamilyProfileModel(
      id: "FAM-01",
      name: "Kamala Perera (Mother)",
      relationship: "Mother",
      role: AccessRole.privileged,
    ),
    FamilyProfileModel(
      id: "FAM-02",
      name: "Sunil Perera (Father)",
      relationship: "Father",
      role: AccessRole.viewOnly,
    ),
    FamilyProfileModel(
      id: "FAM-03",
      name: "Seeya (Grandfather)",
      relationship: "Grandfather",
      role: AccessRole.dependent,
      dob: "1942-07-19",
      gender: "Male",
    ),
  ];

  List<FamilyProfileModel> get familyProfiles => _familyProfiles;

  String? _pendingRequest = "Nimal Perera (Brother)";
  String? get pendingRequest => _pendingRequest;

  void approvePendingRequest() {
    _familyProfiles.add(
      FamilyProfileModel(
        id: "FAM-04",
        name: "Nimal Perera (Brother)",
        relationship: "Brother",
        role: AccessRole.privileged,
      ),
    );
    _pendingRequest = null;
    notifyListeners();
  }

  void denyPendingRequest() {
    _pendingRequest = null;
    notifyListeners();
  }

  void updateDependentProfile(
    String id,
    String newName,
    String newDob,
    String newRel,
  ) {
    final index = _familyProfiles.indexWhere((p) => p.id == id);
    if (index != -1) {
      _familyProfiles[index].name = newName;
      _familyProfiles[index].dob = newDob;
      notifyListeners();
    }
  }

  // --- Customer Support Tickets ---
  final List<SupportTicketModel> _supportTickets = [
    SupportTicketModel(
      id: "TKT-2049",
      subject: "Question about Nawaloka lab PDF OCR unit conversion",
      query: "The glucose readings in Nawaloka reports are displayed in mg/dL.",
      isResolved: true,
      adminReply: "Hello Randinu! Our team verified the unit mapping for Nawaloka Metropolis reports (mg/dL). Your trend graph is now calibrated.",
      userRating: 5,
    ),
    SupportTicketModel(
      id: "TKT-2088",
      subject: "Adding a second dependent profile for my grandmother",
      query: "Can I manage two elderly dependents without phone numbers?",
      isResolved: true,
      adminReply: "You can add multiple dependent sub-profiles under Tab 5 (Family) -> '+ Add Dependent Profile' without needing an email address.",
      userRating: null,
    ),
  ];

  List<SupportTicketModel> get supportTickets => _supportTickets;

  void submitSupportTicket(String subject, String query) {
    final newId = "TKT-${2100 + _supportTickets.length}";
    _supportTickets.insert(
      0,
      SupportTicketModel(
        id: newId,
        subject: subject,
        query: query,
        isResolved: false,
        adminReply: "Thank you for reaching out. A BioLens medical support admin will review your query shortly.",
      ),
    );
    notifyListeners();
  }

  void rateSupportTicket(String id, int rating) {
    final index = _supportTickets.indexWhere((t) => t.id == id);
    if (index != -1) {
      _supportTickets[index].userRating = rating;
      notifyListeners();
    }
  }
}
