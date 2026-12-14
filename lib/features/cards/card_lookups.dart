// The small reads the card sheets lean on: what a typed number is, which
// printed number an unknown tap came from, and the member picker.
//
// Each is its own provider rather than a call from a widget because a widget
// that reaches for a repository is a review failure (PLANNING.md §6), and
// because each wants the same thing from Riverpod: to be cached while a sheet
// is open and gone when it closes.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';

/// What the database says about printed card [cardNo], or `null` for "no such
/// card" -- or one RLS hides, which is the same thing from here.
///
/// Mirrors the console's `lookupCardStock` server action. It is what lets the
/// sheet say "NO. 0004 · held by Sita (M00012)" before anything is submitted,
/// rather than after the RPC has refused.
final cardStockLookupProvider = FutureProvider.autoDispose
    .family<CardStockOverview?, int>((Ref ref, int cardNo) {
      return ref.watch(cardStockRepositoryProvider).getCardStockByNo(cardNo);
    });

/// Chip UID -> printed number, for the recent unknown taps that are already a
/// numbered card.
///
/// Decoration, so a failed read is an empty map and the taps are labelled by
/// UID alone: the desk loses a label, not the ability to pick the tap. The tap
/// list's own failure is shown by the list.
final scanCardNumbersProvider = FutureProvider.autoDispose<Map<String, int>>((
  Ref ref,
) async {
  final scans = await ref.watch(unassignedCardScansProvider.future);
  try {
    final found = await ref
        .read(cardStockRepositoryProvider)
        .findCardStockByUids(scans.map((scan) => scan.cardUid));
    return <String, int>{
      for (final entry in found.entries) entry.key: entry.value.cardNo,
    };
  } on AppFailure {
    return const <String, int>{};
  }
});

/// The assign sheet's member picker.
///
/// A handful of hits in one round trip, like the check-in box
/// (`CheckInSearch`) -- but its own state, because the check-in box is a
/// singleton and a card sheet opened from the Cards screen must not wipe what
/// the desk had typed there. A slow answer to an earlier term never lands over
/// a later one.
class CardMemberSearch extends Notifier<AsyncValue<List<MemberOverview>>> {
  int _generation = 0;

  /// What the state is the answer to, or is being asked for.
  String get term => _term;
  String _term = '';

  @override
  AsyncValue<List<MemberOverview>> build() =>
      const AsyncValue<List<MemberOverview>>.data(<MemberOverview>[]);

  /// Shorter than two characters is no search, as in the console: one digit
  /// matches half the gym.
  Future<void> search(String term) async {
    final String trimmed = term.trim();
    if (trimmed == _term && !state.hasError) {
      return;
    }
    _term = trimmed;
    final int generation = ++_generation;
    if (trimmed.length < 2) {
      state = const AsyncValue<List<MemberOverview>>.data(<MemberOverview>[]);
      return;
    }

    state = const AsyncValue<List<MemberOverview>>.loading();
    final AsyncValue<List<MemberOverview>> result = await AsyncValue.guard(
      () =>
          ref.read(membersRepositoryProvider).searchMembersForCheckIn(trimmed),
    );
    if (generation == _generation && ref.mounted) {
      state = result;
    }
  }

  void clear() {
    _term = '';
    _generation++;
    state = const AsyncValue<List<MemberOverview>>.data(<MemberOverview>[]);
  }
}

final cardMemberSearchProvider =
    NotifierProvider.autoDispose<
      CardMemberSearch,
      AsyncValue<List<MemberOverview>>
    >(CardMemberSearch.new);

/// The number the next print run would start at, for the owner's and
/// manager's "print new cards" hint. `null` when it could not be read: the
/// hint is then just the instruction, rather than a number that is a guess
/// (the console falls back to 1, which on a gym with 130 cards is a wrong
/// number stated confidently).
final nextFreeCardNoProvider = FutureProvider.autoDispose<int?>((
  Ref ref,
) async {
  try {
    return await ref.read(cardStockRepositoryProvider).nextFreeCardNo();
  } on AppFailure {
    return null;
  }
});
