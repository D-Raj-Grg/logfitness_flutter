// When a member search box asks the server on its own. The wait and the
// loading state are the app's shared ones (`features/common/search_view.dart`).
import 'package:logfitness_flutter/data/members/members_repository.dart';

/// Typing fewer characters than this does not search on its own. The
/// keyboard's search key still does, which is how card number 4 is found.
const int kMemberSearchMinLength = 2;

/// What a box holding [typed] should search for as it is typed, or the empty
/// string for the unsearched list.
String liveSearchTerm(String typed, {int minLength = kMemberSearchMinLength}) =>
    sanitizeSearchTerm(typed).length < minLength ? '' : typed.trim();
