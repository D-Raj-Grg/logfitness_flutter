// The branch switcher in the staff shell's side menu (it was in the app bar
// until the menu landed, Task 2.0). TASKS.md Phase 5:
// "Branch switcher in the staff shell, options limited to branch_ids[] from
// claims."
//
// It offers exactly what the claim carries and nothing else. That is a
// convenience, not a boundary — see `branch_scope.dart`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

const Key branchSwitcherKey = Key('branch-switcher');

/// Sentinel for the aggregate entry, so `null` can stay the "no branch
/// selected" value in [SelectedBranch] without a nullable menu value.
const String _aggregateValue = '__all__';

/// Whether the switcher has anything to offer, and so whether the shell
/// should say which branch is in scope.
///
/// Most gyms in this market are a single outlet, and for them a branch control
/// is a permanent no-op in a valuable strip of the screen. `canSwitch` is
/// claims-derived, and an owner's claim says "the whole org" whether that org
/// has one branch or fifty -- so the claim cannot answer this and the branch
/// list has to. One branch means nothing to switch between, and an empty
/// dropdown teaches a person at a counter that the header holds nothing
/// useful. While the list has not loaded, the claim's answer stands.
///
/// Shared by [BranchSwitcher] and the app bar's scope label so the two appear
/// and disappear together.
final branchSwitcherOfferedProvider = Provider<bool>((ref) {
  if (!ref.watch(branchScopeProvider).canSwitch) {
    return false;
  }
  final int? realBranchCount = ref.watch(branchesProvider).value?.length;
  return realBranchCount == null || realBranchCount >= 2;
});

/// "All branches" for an owner covers the org, including a branch created
/// since this token was minted; for everyone else it means "all of mine". The
/// wording has to differ, because to a manager the two are not the same claim
/// about what they are seeing.
String _aggregateLabel(BranchScope scope) =>
    scope.isOrgWide ? 'All branches' : 'All my branches';

/// What [scope] is looking at, in words: the branch's name, or the aggregate.
///
/// The one phrase for it, used by the switcher's button and by the app bar, so
/// the two never describe the same selection differently.
String branchScopeLabel(BranchScope scope, Map<String, String> names) {
  final String? selected = scope.selectedBranchId;
  return selected == null
      ? _aggregateLabel(scope)
      : branchLabel(selected, names);
}

/// A [PopupMenuButton] over the branches on the `branch_ids[]` claim.
///
/// Renders nothing when there is only one thing to look at — a front desk
/// assigned to a single branch has no decision to make, and an inert control
/// only invites one. See [branchSwitcherOfferedProvider].
class BranchSwitcher extends ConsumerWidget {
  const BranchSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(branchSwitcherOfferedProvider)) {
      return const SizedBox.shrink();
    }

    final scope = ref.watch(branchScopeProvider);
    final names = ref.watch(branchNamesProvider);
    final theme = Theme.of(context);

    final aggregateLabel = _aggregateLabel(scope);
    final selected = scope.selectedBranchId;

    return PopupMenuButton<String>(
      key: branchSwitcherKey,
      tooltip: 'Branch',
      initialValue: selected ?? _aggregateValue,
      onSelected: (String value) => ref
          .read(selectedBranchProvider.notifier)
          .select(value == _aggregateValue ? null : value),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: _aggregateValue,
          child: Text(aggregateLabel),
        ),
        if (scope.options.isNotEmpty) const PopupMenuDivider(),
        for (final String branchId in scope.options)
          PopupMenuItem<String>(
            value: branchId,
            child: Text(branchLabel(branchId, names)),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.store_mall_directory_outlined,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                branchScopeLabel(scope, names),
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge,
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );
  }
}

/// What to call [branchId] on screen.
///
/// Claims carry ids only, and there is no `branches` repository in this app
/// yet, so until [branchNamesProvider] is backed by one this degrades to a
/// short prefix of the uuid — recognisable enough to tell two branches apart
/// without pretending to be a name.
String branchLabel(String branchId, Map<String, String> names) {
  final name = names[branchId];
  if (name != null && name.isNotEmpty) {
    return name;
  }
  return branchId.length > 8 ? 'Branch ${branchId.substring(0, 8)}' : branchId;
}
