import 'package:flutter/foundation.dart';
import 'package:biolens/core/models/support_model.dart';
import 'package:biolens/core/repositories/reports_repository_contract.dart';
import 'package:biolens/core/state/notification_state.dart';
import 'package:biolens/core/state/reports_store.dart';
import 'package:biolens/core/state/session_state.dart';
import 'package:biolens/features/auth/data/auth_repository.dart';
import 'package:biolens/features/auth/state/auth_state.dart';
import 'package:biolens/features/chat/data/chat_repository.dart';
import 'package:biolens/features/chat/state/chat_state.dart';
import 'package:biolens/features/doctor_share/data/doctor_share_repository.dart';
import 'package:biolens/features/doctor_share/state/doctor_share_state.dart';
import 'package:biolens/features/family/data/family_repository.dart';
import 'package:biolens/features/family/state/family_state.dart';
import 'package:biolens/features/home/data/home_repository.dart';
import 'package:biolens/features/home/state/home_state.dart';
import 'package:biolens/features/reports/data/reports_repository.dart';
import 'package:biolens/features/reports/state/reports_filter_state.dart';

enum BioLensTab { home, reports, chat, doctorShare, family }

/// Thin root compositor (< 120 lines) that wires core shared states and
/// feature-scoped states while exposing tab navigation and support tickets.
class BioLensAppState extends ChangeNotifier {
  late final SessionState session;
  late final ReportsStore reportsStore;
  late final NotificationState notificationState;
  late final AuthState auth;
  late final HomeState home;
  late final ReportsFilterState reportsFilter;
  late final ChatState chat;
  late final DoctorShareState doctorShare;
  late final FamilyState family;

  int _currentTab = 0;
  int get currentTab => _currentTab;

  final List<SupportTicketModel> _supportTickets = [
    const SupportTicketModel(
      id: 'TKT-2049',
      subject: 'Question about Nawaloka lab PDF OCR unit conversion',
      query: 'The glucose readings in Nawaloka reports are displayed in mg/dL.',
      isResolved: true,
      adminReply: 'Hello Randinu! Our team verified the unit mapping for Nawaloka Metropolis reports (mg/dL). Your trend graph is now calibrated.',
      userRating: 5,
    ),
    const SupportTicketModel(
      id: 'TKT-2088',
      subject: 'Adding a second dependent profile for my grandmother',
      query: 'Can I manage two elderly dependents without phone numbers?',
      isResolved: true,
      adminReply: "You can add multiple dependent sub-profiles under Tab 5 (Family) -> '+ Add Dependent Profile' without needing an email address.",
      userRating: null,
    ),
  ];

  List<SupportTicketModel> get supportTickets =>
      List.unmodifiable(_supportTickets);

  /// Supports optional repository dependency injection so unit tests and
  /// production API clients can swap implementations without modifying UI code.
  BioLensAppState({
    AuthRepository? authRepository,
    ReportsRepositoryContract? reportsRepository,
    HomeRepository? homeRepository,
    ChatRepository? chatRepository,
    DoctorShareRepository? doctorShareRepository,
    FamilyRepository? familyRepository,
  }) {
    final authRepo = authRepository ?? const MockAuthRepository();
    session = SessionState(initialAccounts: authRepo.loadSeedAccounts());
    reportsStore = ReportsStore(
      reportsRepository ?? const MockReportsRepository(),
    );
    notificationState = NotificationState();
    auth = AuthState(
      repository: authRepo,
      session: session,
      onResetNavigation: () => setTab(0),
    );
    home = HomeState(homeRepository ?? const MockHomeRepository());
    reportsFilter = ReportsFilterState();
    chat = ChatState(chatRepository ?? const MockChatRepository());
    doctorShare = DoctorShareState(
      doctorShareRepository ?? const MockDoctorShareRepository(),
    );
    family = FamilyState(
      repository: familyRepository ?? const MockFamilyRepository(),
      session: session,
      notifications: notificationState,
    );
  }

  @override
  void dispose() {
    session.dispose();
    reportsStore.dispose();
    notificationState.dispose();
    auth.dispose();
    home.dispose();
    reportsFilter.dispose();
    chat.dispose();
    doctorShare.dispose();
    family.dispose();
    super.dispose();
  }

  void setTab(int index, {String? chatContext}) {
    _currentTab = index;
    if (chatContext != null) {
      chat.setChatContext(chatContext);
    }
    notifyListeners();
  }

  void setTabEnum(BioLensTab tab, {String? chatContext}) {
    setTab(tab.index, chatContext: chatContext);
  }

  void submitSupportTicket(String subject, String query) {
    final newId = 'TKT-${2100 + _supportTickets.length}';
    _supportTickets.insert(
      0,
      SupportTicketModel(
        id: newId,
        subject: subject,
        query: query,
        isResolved: false,
        adminReply: 'Thank you for reaching out. A BioLens medical support admin will review your query shortly.',
      ),
    );
    notifyListeners();
  }

  void rateSupportTicket(String id, int rating) {
    final index = _supportTickets.indexWhere((t) => t.id == id);
    if (index != -1) {
      _supportTickets[index] = _supportTickets[index].copyWith(
        userRating: rating,
      );
      notifyListeners();
    }
  }
}
