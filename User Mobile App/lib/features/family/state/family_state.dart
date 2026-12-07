import 'package:flutter/foundation.dart';
import 'package:biolens/core/models/family_model.dart';
import 'package:biolens/core/models/notification_model.dart';
import 'package:biolens/core/models/user_model.dart';
import 'package:biolens/core/state/notification_state.dart';
import 'package:biolens/core/state/session_state.dart';

import '../data/family_repository.dart';

class FamilyState extends ChangeNotifier {
  final SessionState session;
  final NotificationState notifications;
  final List<FamilyProfileModel> _familyProfiles;
  final List<FamilyInviteModel> _sentInvites = [];
  String? _pendingRequest;

  FamilyState({
    required FamilyRepository repository,
    required this.session,
    required this.notifications,
  }) : _familyProfiles = List<FamilyProfileModel>.from(
         repository.loadInitialProfiles(),
       ),
       _pendingRequest = repository.loadInitialPendingRequest();

  List<FamilyProfileModel> get familyProfiles =>
      List.unmodifiable(_familyProfiles);
  List<FamilyInviteModel> get sentInvites => List.unmodifiable(_sentInvites);
  String? get pendingRequest => _pendingRequest;

  void addChildProfile({
    required String name,
    required String relationship,
    String? dob,
    String? gender,
    String? bloodType,
    String? notes,
  }) {
    final newId = 'FAM-${DateTime.now().millisecondsSinceEpoch % 100000}';
    final cleanName = name.trim();
    final childProfile = FamilyProfileModel(
      id: newId,
      name: cleanName,
      relationship: relationship.trim().isNotEmpty
          ? relationship.trim()
          : 'Child',
      myRelationshipToThem: session.currentUser.gender.toLowerCase() == 'female'
          ? 'Mother'
          : 'Father',
      role: AccessRole.privileged,
      dob: dob,
      gender: gender ?? 'Not Specified',
      username:
          "${cleanName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}_jr",
      bloodType: bloodType,
      notes: notes,
      iHaveAccess: true,
      hasAccessToMe: false,
    );
    _familyProfiles.add(childProfile);
    notifyListeners();
  }

  String getComplementaryRelationship(String theirRole) {
    final clean = theirRole.trim().toLowerCase();
    final isMale = session.currentUser.gender.toLowerCase() == 'male';
    final isFemale = session.currentUser.gender.toLowerCase() == 'female';

    if (clean == 'mother' || clean == 'father' || clean == 'parent') {
      return isMale ? 'Son' : (isFemale ? 'Daughter' : 'Child');
    } else if (clean == 'son' || clean == 'daughter' || clean == 'child') {
      return isMale ? 'Father' : (isFemale ? 'Mother' : 'Parent');
    } else if (clean == 'brother' || clean == 'sister' || clean == 'sibling') {
      return isMale ? 'Brother' : (isFemale ? 'Sister' : 'Sibling');
    } else if (clean == 'spouse' ||
        clean == 'partner' ||
        clean == 'husband' ||
        clean == 'wife') {
      return isMale ? 'Husband' : (isFemale ? 'Wife' : 'Spouse');
    } else if (clean == 'grandmother' ||
        clean == 'grandfather' ||
        clean == 'grandparent') {
      return isMale ? 'Grandson' : (isFemale ? 'Granddaughter' : 'Grandchild');
    } else if (clean == 'grandson' ||
        clean == 'granddaughter' ||
        clean == 'grandchild') {
      return isMale
          ? 'Grandfather'
          : (isFemale ? 'Grandmother' : 'Grandparent');
    } else if (clean == 'guardian') {
      return 'Ward / Dependent';
    } else if (clean == 'ward' || clean == 'dependent') {
      return 'Guardian / Caregiver';
    } else if (clean == 'caregiver') {
      return 'Patient';
    }
    return isMale ? 'Son' : (isFemale ? 'Daughter' : 'Family Member');
  }

  void sendFamilyInvite({
    required String username,
    required String fullName,
    FamilyInviteType inviteType = FamilyInviteType.inviteToMyProfile,
    required String theirRelationshipToMe,
    required String myRelationshipToThem,
    required AccessRole role,
  }) {
    final cleanUser = username.replaceAll('@', '').trim();
    final invite = FamilyInviteModel(
      id: 'INV-${DateTime.now().millisecondsSinceEpoch}',
      username: cleanUser,
      fullName: fullName.isNotEmpty ? fullName : cleanUser,
      inviteType: inviteType,
      theirRelationshipToMe: theirRelationshipToMe,
      myRelationshipToThem: myRelationshipToThem,
      role: role,
      sentTime: 'Just now',
    );
    _sentInvites.insert(0, invite);

    final isInvite = inviteType == FamilyInviteType.inviteToMyProfile;
    notifications.addNotification(
      NotificationItemModel(
        id: 'NOTIF-${DateTime.now().millisecondsSinceEpoch}',
        iconType: isInvite
            ? NotificationIconType.inviteSent
            : NotificationIconType.caregiverRequest,
        title: isInvite
            ? 'Family Access Invite Sent'
            : 'Caregiver Access Request Sent',
        subtitle: isInvite
            ? 'Invited @$cleanUser ($theirRelationshipToMe) to access your health data.'
            : "Requested access to @$cleanUser's ($theirRelationshipToMe) data as their $myRelationshipToThem.",
        time: 'Just now',
        isRead: false,
      ),
    );
    notifyListeners();
  }

  void cancelSentInvite(String id) {
    _sentInvites.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  void approvePendingRequest() {
    _familyProfiles.add(
      const FamilyProfileModel(
        id: 'FAM-04',
        name: 'Nimal Perera',
        relationship: 'Brother',
        role: AccessRole.privileged,
        username: 'nimal_p',
        iHaveAccess: false,
        hasAccessToMe: true,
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
      _familyProfiles[index] = _familyProfiles[index].copyWith(
        name: newName,
        dob: newDob,
        relationship: newRel.isNotEmpty
            ? newRel
            : _familyProfiles[index].relationship,
      );
      notifyListeners();
    }
  }

  void removeFamilyProfile(String id) {
    _familyProfiles.removeWhere((f) => f.id == id);
    notifyListeners();
  }
}
