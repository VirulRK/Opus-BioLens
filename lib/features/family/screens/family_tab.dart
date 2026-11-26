import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/session_state.dart';

import '../state/family_state.dart';

class FamilyTab extends StatelessWidget {
  final FamilyState familyState;
  final SessionState sessionState;

  const FamilyTab({
    super.key,
    required this.familyState,
    required this.sessionState,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Family Module Placeholder'));
  }
}
