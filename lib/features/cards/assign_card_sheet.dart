// Handing a printed card to a member, starting from the card.
//
// Mirrors the console's `components/cards/assign-card-dialog.tsx`: find the
// member the way the check-in box does (phone, name, or code), pick, confirm.
// The other direction -- starting from the member and typing the number off the
// plastic -- is `member_card_sheet.dart`; both end in the same
// `assign_card_stock_to_member`.
//
// WHEN THE CARD HAS NO CHIP YET (`needsChip`) the sheet also asks which chip,
// and the RPC links it on the way: the "type the number, tap the card" path.
//
// A MEMBER WHO ALREADY HOLDS A CARD needs "Replace their existing card" ticked
// or the RPC refuses. The console decides "holds a card" from the member's
// printed number alone, so a member carrying an older chip with no number reads
// as holding nothing and the refusal arrives after the press. This reads the
// member's live card instead (`memberLiveCardProvider`), which covers both
// kinds -- the same fact, from the table that actually holds it.
//
// A refusal -- the card is in someone's hand, a branch-scoped manager handing
// out another branch's member's card (`42501`) -- is shown inside the sheet in
// the database's own words, and nothing on the list behind it moves.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/member_card.dart';
import 'package:logfitness_flutter/data/members/member_cards_repository.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/features/cards/card_actions_controller.dart';
import 'package:logfitness_flutter/features/cards/card_lookups.dart';
import 'package:logfitness_flutter/features/cards/card_uid_picker.dart';
import 'package:logfitness_flutter/features/cards/card_widgets.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';

/// Opens the sheet. Resolves to the success message when the card was
/// assigned, `null` when the desk backed out.
///
/// [needsChip] is true for a card whose chip has not been linked yet.
Future<String?> showAssignCardSheet(
  BuildContext context, {
  required int cardNo,
  bool needsChip = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does not
    // see, so a swipe mid-save would lose the result.
    showDragHandle: false,
    enableDrag: false,
    builder: (BuildContext sheetContext) =>
        AssignCardSheet(cardNo: cardNo, needsChip: needsChip),
  );
}

/// How long the desk stops typing before the search goes out.
const Duration kMemberSearchDebounce = Duration(milliseconds: 250);

/// The sheet's contents. Public so a test can pump it without a navigator.
class AssignCardSheet extends ConsumerStatefulWidget {
  const AssignCardSheet({
    required this.cardNo,
    this.needsChip = false,
    super.key,
  });

  final int cardNo;
  final bool needsChip;

  @override
  ConsumerState<AssignCardSheet> createState() => _AssignCardSheetState();
}

class _AssignCardSheetState extends ConsumerState<AssignCardSheet> {
  final TextEditingController _term = TextEditingController();
  final TextEditingController _manual = TextEditingController();
  Timer? _debounce;
  MemberOverview? _picked;
  bool _replace = false;
  // The term the last search was sent for. Until the debounce fires the box
  // says nothing: "No members match." for a name still being typed is wrong.
  String? _searchedTerm;
  String? _choice;
  AppFailure? _failure;

  @override
  void dispose() {
    _debounce?.cancel();
    _term.dispose();
    _manual.dispose();
    super.dispose();
  }

  void _onTermChanged(String value) {
    // Typing again un-picks: the desk is looking for somebody else.
    setState(() {
      _picked = null;
      _replace = false;
      _searchedTerm = null;
    });
    _debounce?.cancel();
    _debounce = Timer(kMemberSearchDebounce, () {
      setState(() => _searchedTerm = value);
      ref.read(cardMemberSearchProvider.notifier).search(value);
    });
  }

  void _pick(MemberOverview member) {
    setState(() {
      _picked = member;
      _replace = false;
      _failure = null;
    });
  }

  Future<void> _assign({
    required MemberOverview member,
    required String uid,
    required bool replace,
  }) async {
    setState(() => _failure = null);
    final CardActionOutcome outcome = await ref
        .read(cardActionsProvider.notifier)
        .assign(
          memberId: member.id,
          cardNo: widget.cardNo,
          cardUid: widget.needsChip ? uid : null,
          replace: replace,
        );
    if (!mounted) {
      return;
    }
    switch (outcome) {
      case CardActionSucceeded(:final message):
        Navigator.of(context).pop(message);
      case CardActionFailed(:final failure):
        setState(() => _failure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool busy = ref.watch(cardActionsProvider);
    final String label = cardLabel(widget.cardNo);
    final MemberOverview? picked = _picked;

    final List<UnassignedCardScan> scans = widget.needsChip
        ? (ref.watch(unassignedCardScansProvider).value ??
              const <UnassignedCardScan>[])
        : const <UnassignedCardScan>[];
    final String uid = pickedCardUid(
      scans: scans,
      choice: _choice,
      manualUid: _manual.text,
    );

    // Whether the picked member already holds a card, of either kind. While
    // it is unread the answer is "maybe", and the number on the overview row
    // is the best evidence there is.
    final AsyncValue<MemberCard?>? live = picked == null
        ? null
        : ref.watch(memberLiveCardProvider(picked.id));
    final bool holdsCard =
        picked != null && (picked.cardNo != null || live?.value != null);
    final bool readingCard = live?.isLoading ?? false;

    final bool canSubmit =
        !busy &&
        !readingCard &&
        picked != null &&
        (!widget.needsChip || uid.isNotEmpty) &&
        (!holdsCard || _replace);

    return CardSheetFrame(
      busy: busy,
      title: 'Assign $label',
      description:
          'Find the member who is taking this card.'
          '${widget.needsChip ? ' Tap it on a reader and pick the tap to link its chip.' : ''}'
          ' Door access then follows their membership status and dues.',
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('assign-member-search'),
          controller: _term,
          enabled: !busy,
          autocorrect: false,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            labelText: 'Member',
            hintText: 'Phone, name, or member code',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: _onTermChanged,
        ),
        const SizedBox(height: Brand.spaceSm),
        if (picked != null)
          _PickedMember(
            member: picked,
            onChange: busy
                ? null
                : () => setState(() {
                    _picked = null;
                    _replace = false;
                  }),
          )
        else
          _Hits(
            term: _term.text,
            searched: _searchedTerm == _term.text,
            onPick: busy ? null : _pick,
          ),
        if (widget.needsChip) ...<Widget>[
          const SizedBox(height: Brand.spaceMd),
          CardUidPicker(
            choice: _choice,
            manualController: _manual,
            enabled: !busy,
            onChoice: (String value) => setState(() => _choice = value),
            onManualChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: Brand.spaceSm),
        CheckboxListTile(
          key: const ValueKey<String>('assign-replace'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _replace,
          onChanged: busy
              ? null
              : (bool? value) => setState(() => _replace = value ?? false),
          title: const Text('Replace their existing card'),
          subtitle: holdsCard
              ? Text(
                  '(they hold one now)',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                )
              : null,
        ),
        if (_failure != null) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          FailureView(failure: _failure!),
        ],
        const SizedBox(height: Brand.spaceMd),
        FilledButton(
          key: const ValueKey<String>('assign-submit'),
          onPressed: canSubmit
              ? () => _assign(member: picked, uid: uid, replace: _replace)
              : null,
          child: Text(busy ? 'Assigning...' : 'Assign $label'),
        ),
      ],
    );
  }
}

/// The member the desk picked, with a way to pick somebody else.
class _PickedMember extends StatelessWidget {
  const _PickedMember({required this.member, required this.onChange});

  final MemberOverview member;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(Brand.radiusMedium),
      ),
      child: ListTile(
        key: const ValueKey<String>('assign-picked-member'),
        title: Text(member.fullName),
        subtitle: Text(_memberLine(member)),
        trailing: TextButton(onPressed: onChange, child: const Text('Change')),
      ),
    );
  }
}

/// "M00012 · 9800000000 · holds NO. 0004".
String _memberLine(MemberOverview member) => <String>[
  member.memberCode,
  member.phone,
  if (member.cardNo != null) 'holds ${cardLabel(member.cardNo!)}',
].join(' · ');

/// The member search's answer: hits, "No members match.", or nothing yet.
class _Hits extends ConsumerWidget {
  const _Hits({
    required this.term,
    required this.searched,
    required this.onPick,
  });

  final String term;

  /// Whether the search has been sent for [term]. Watched either way, so the
  /// provider is alive for the answer to land in.
  final bool searched;
  final ValueChanged<MemberOverview>? onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Nothing to say until there is enough to search for.
    if (term.trim().length < 2) {
      return const SizedBox.shrink();
    }
    final AsyncValue<List<MemberOverview>> hits = ref.watch(
      cardMemberSearchProvider,
    );
    if (!searched) {
      return const SizedBox.shrink();
    }

    return AsyncValueView<List<MemberOverview>>(
      value: hits,
      onRetry: () => ref.read(cardMemberSearchProvider.notifier).search(term),
      isEmpty: (List<MemberOverview> rows) => rows.isEmpty,
      emptyMessage: 'No members match.',
      data: (List<MemberOverview> rows) => Column(
        children: <Widget>[
          for (final MemberOverview member in rows)
            ListTile(
              key: ValueKey<String>('assign-hit-${member.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(member.fullName),
              subtitle: Text(_memberLine(member)),
              onTap: onPick == null ? null : () => onPick!(member),
            ),
        ],
      ),
    );
  }
}
