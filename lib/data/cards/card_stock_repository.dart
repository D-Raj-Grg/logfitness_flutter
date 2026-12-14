// Printed cards: the stock list, who holds a card, and the four writes.
// Mirrors the web console's `logfitness_saas/lib/db/card-stock.ts` function for
// function, against the same view and the same RPCs --
// `20261108100000_card_stock.sql` (`next_free_card_no`,
// `assign_card_stock_to_member`), `20261108100010_card_stock_hardening.sql`
// (`link_card_stock_uid`, `set_card_stock_status` as they now stand) and
// `20261202120000_member_card_holders.sql`. Every deviation from the TypeScript
// is commented where it happens.
//
// What is deliberately not here: `create_card_stock_range` and the card
// designer. Numbering a run of blank cards is a purchasing decision that ends
// in a print-shop PDF, and that stays on the desktop (TASKS.md, "2.0 parity
// programme").
//
// WRITES ARE RPCs, NEVER TABLE WRITES. `card_stock` has no client write policy;
// the three RPCs are the only way in, and they carry the rules (a chip is one
// physical card, a card in somebody's hand cannot be marked lost, a lost card
// cannot be handed out). Their sentences are written for the desk and reach the
// screen as written -- see `mapError`.
//
// RLS is the tenant boundary; no client-side `org_id` filter appears here.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/members/member_card.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'card_stock_repository.g.dart';

/// Rows per page. Mirrors the console's `DEFAULT_PAGE_SIZE`.
const int kCardPageSize = 25;

/// The status filter on the printed-stock list. Names are the console's
/// `CARD_STOCK_FILTERS`.
///
/// `unlinked` is not a status: it is a free card with no chip yet -- printed
/// and numbered, not yet tapped on a reader. Every other value is one
/// `effective_status`.
enum CardStockFilter { all, assigned, free, unlinked, lost, retired }

/// Which members the cards-in-use list shows. Names are the console's
/// `CARD_HOLDER_FILTERS`, and `card_kind`'s own values.
enum CardHolderFilter { all, old, printed, none }

/// What the printed-stock list is narrowed to.
class CardStockListQuery {
  const CardStockListQuery({
    this.q = '',
    this.status = CardStockFilter.all,
    this.page = 1,
    this.pageSize = kCardPageSize,
  });

  final String q;
  final CardStockFilter status;

  /// One-based.
  final int page;
  final int pageSize;

  bool get isFiltered => q.trim().isNotEmpty || status != CardStockFilter.all;

  CardStockListQuery copyWith({
    String? q,
    CardStockFilter? status,
    int? page,
  }) => CardStockListQuery(
    q: q ?? this.q,
    status: status ?? this.status,
    page: page ?? this.page,
    pageSize: pageSize,
  );
}

/// What the cards-in-use list is narrowed to.
class CardHolderListQuery {
  const CardHolderListQuery({
    this.q = '',
    this.status = CardHolderFilter.all,
    this.page = 1,
    this.pageSize = kCardPageSize,
  });

  final String q;
  final CardHolderFilter status;
  final int page;
  final int pageSize;

  bool get isFiltered => q.trim().isNotEmpty || status != CardHolderFilter.all;

  CardHolderListQuery copyWith({
    String? q,
    CardHolderFilter? status,
    int? page,
  }) => CardHolderListQuery(
    q: q ?? this.q,
    status: status ?? this.status,
    page: page ?? this.page,
    pageSize: pageSize,
  );
}

/// One page of either list. [total] counts the whole filtered set, not the
/// page, so the footer can say what is being left out.
class CardPage<T> {
  const CardPage({
    required this.rows,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<T> rows;
  final int total;
  final int page;
  final int pageSize;

  bool get hasMore => page * pageSize < total;
}

/// The `or()` expression the printed-stock search box expands to, or `null`
/// when there is nothing to search for. Mirrors the term handling in the
/// console's `listCardStock`, character for character.
///
/// A term made of digits is a printed number: an exact match, plus every
/// number that starts with those digits ("00" finds 0001 to 0099), because the
/// desk reads the card from across the counter one digit at a time. Anything
/// else looks through the holder's name, their member code, and the chip UID.
///
/// `%`, `_`, `,` and the parentheses are stripped rather than escaped: they
/// are the syntax of the `or` expression itself.
String? cardStockSearchFilter(String? q) {
  final String term = (q ?? '').trim();
  if (term.isEmpty) {
    return null;
  }

  final String digits = term.replaceFirst(
    RegExp(r'^no\.?\s*', caseSensitive: false),
    '',
  );
  if (RegExp(r'^\d{1,4}$').hasMatch(digits)) {
    return 'card_no.eq.${int.parse(digits)},card_no_text.like.$digits%';
  }

  final String escaped = term.replaceAll(RegExp(r'[%_,()]'), ' ').trim();
  if (escaped.isEmpty) {
    return null;
  }
  final String hex = escaped
      .replaceAll(RegExp('[^0-9A-Fa-f]'), '')
      .toUpperCase();
  final String uidClause = hex.length >= 2 ? ',card_uid.ilike.$hex%' : '';
  return 'holder_name.ilike.%$escaped%,member_code.ilike.$escaped%$uidClause';
}

/// The same for the cards-in-use list: name, member code, phone, the chip UID
/// when the whole term is hex, and the printed number when it is a short run
/// of digits. Mirrors the term handling in the console's `listCardHolders`.
String? cardHolderSearchFilter(String? q) {
  final String term = (q ?? '')
      .trim()
      .replaceAll(RegExp(r'[%_,()]'), ' ')
      .trim();
  if (term.isEmpty) {
    return null;
  }

  final String hex = term.replaceAll(RegExp('[^0-9A-Fa-f]'), '').toUpperCase();
  final String uidClause = hex.length >= 2 && hex.length == term.length
      ? ',card_uid.ilike.$hex%'
      : '';
  final String digits = term.replaceFirst(
    RegExp(r'^no\.?\s*', caseSensitive: false),
    '',
  );
  final String noClause = RegExp(r'^\d{1,4}$').hasMatch(digits)
      ? ',card_no_text.like.${digits.padLeft(4, '0')}%'
      : '';
  return 'full_name.ilike.%$term%,member_code.ilike.$term%,'
      'phone.ilike.%$term%$uidClause$noClause';
}

/// `link_card_stock_uid(p_card_no, p_card_uid)`. Not reordered, not renamed.
Map<String, dynamic> linkCardStockUidParams({
  required int cardNo,
  required String cardUid,
}) => <String, dynamic>{'p_card_no': cardNo, 'p_card_uid': cardUid};

/// `assign_card_stock_to_member(p_member_id, p_card_no, p_card_uid, p_replace)`.
///
/// `p_card_uid` is left out when not given -- and a blank one is "not given",
/// as in the console's `cardUid ? { p_card_uid } : {}` -- so the RPC sees its
/// own default rather than an empty string it would try to normalise.
Map<String, dynamic> assignCardStockParams({
  required String memberId,
  required int cardNo,
  String? cardUid,
  bool replace = false,
}) => rpcParams(<String, dynamic>{
  'p_member_id': memberId,
  'p_card_no': cardNo,
  'p_card_uid': (cardUid == null || cardUid.isEmpty) ? null : cardUid,
  'p_replace': replace,
});

/// `set_card_stock_status(p_card_no, p_status, p_reason)`. An empty reason is
/// omitted, as in the console: a card found again needs none, and lost or
/// retired is refused by the RPC without one.
Map<String, dynamic> setCardStockStatusParams({
  required int cardNo,
  required CardStockStatus status,
  String? reason,
}) => rpcParams(<String, dynamic>{
  'p_card_no': cardNo,
  'p_status': status.toDb(),
  'p_reason': (reason == null || reason.isEmpty) ? null : reason,
});

/// Reads `card_stock_overview` and `member_card_holders`, and calls the card
/// stock RPCs.
class CardStockRepository {
  const CardStockRepository(this._client);

  final SupabaseClient _client;

  static const String _overview = 'card_stock_overview';
  static const String _holders = 'member_card_holders';

  /// The printed cards, by number. Mirrors `listCardStock`.
  ///
  /// Deviation: no "stale bookmark past the last page" retry. The console's
  /// page is a URL a person can hand-edit; this list only ever asks for page
  /// `n + 1` of a list it has just read, so an out-of-range page is a row
  /// deleted in between and the next refresh corrects it.
  Future<CardPage<CardStockOverview>> listCardStock(CardStockListQuery query) {
    return guardFailures(() async {
      PostgrestFilterBuilder<PostgrestList> request = _client
          .from(_overview)
          .select('*');

      switch (query.status) {
        case CardStockFilter.all:
          break;
        case CardStockFilter.unlinked:
          request = request
              .eq('effective_status', 'free')
              .isFilter('card_uid', null);
        case CardStockFilter.assigned:
        case CardStockFilter.free:
        case CardStockFilter.lost:
        case CardStockFilter.retired:
          request = request.eq('effective_status', query.status.name);
      }

      final String? search = cardStockSearchFilter(query.q);
      if (search != null) {
        request = request.or(search);
      }

      final int from = (query.page - 1) * query.pageSize;
      final PostgrestResponse<PostgrestList> response = await request
          // postgrest-dart's `order` defaults to descending, where the
          // console's defaults to ascending. A card list that counts down from
          // 9999 is not the list the desk reads.
          .order('card_no', ascending: true)
          .range(from, from + query.pageSize - 1)
          .count(CountOption.exact);

      return CardPage<CardStockOverview>(
        rows: response.data
            .map((Map<String, dynamic> row) => CardStockOverview.fromJson(row))
            .toList(growable: false),
        total: response.count,
        page: query.page,
        pageSize: query.pageSize,
      );
    });
  }

  /// One printed card by number, or `null` when there is none -- or RLS hides
  /// it, which is indistinguishable by design. Mirrors `getCardStockByNo`.
  Future<CardStockOverview?> getCardStockByNo(int cardNo) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from(_overview)
          .select('*')
          .eq('card_no', cardNo)
          .maybeSingle();
      return row == null ? null : CardStockOverview.fromJson(row);
    });
  }

  /// The number the next print run would start at. Mirrors `nextFreeCardNo`.
  Future<int> nextFreeCardNo() {
    return guardFailures(() async {
      final dynamic result = await _client.rpc<dynamic>('next_free_card_no');
      return (result as num).toInt();
    });
  }

  /// Tells card [cardNo] which chip is inside it. Mirrors `linkCardStockUid`.
  ///
  /// Refused, in words, when the chip is already live for anyone, already
  /// another number, or the card is not free.
  Future<CardStock> linkCardStockUid({
    required int cardNo,
    required String cardUid,
  }) {
    return guardFailures(() async {
      final dynamic result = await _client.rpc<dynamic>(
        'link_card_stock_uid',
        params: linkCardStockUidParams(cardNo: cardNo, cardUid: cardUid),
      );
      return CardStock.fromJson(_asRow(result));
    });
  }

  /// Hands card [cardNo] to a member. Mirrors `assignCardStockToMember`.
  ///
  /// With [cardUid] it also links a chip that was never tapped before -- the
  /// "type the number, tap the card" path. Security invoker: it ends in
  /// `assign_member_card`, so the `member_cards` insert policy decides, and a
  /// branch-scoped manager handing a card to another branch's member is a
  /// `42501`, which reaches the desk as the refusal sentence.
  Future<MemberCard> assignCardStockToMember({
    required String memberId,
    required int cardNo,
    String? cardUid,
    bool replace = false,
  }) {
    return guardFailures(() async {
      final dynamic result = await _client.rpc<dynamic>(
        'assign_card_stock_to_member',
        params: assignCardStockParams(
          memberId: memberId,
          cardNo: cardNo,
          cardUid: cardUid,
          replace: replace,
        ),
      );
      return MemberCard.fromJson(_asRow(result));
    });
  }

  /// Lost, retired, or found again. Mirrors `setCardStockStatus`. The RPC
  /// refuses while someone holds the card, and without a reason for lost or
  /// retired.
  Future<CardStock> setCardStockStatus({
    required int cardNo,
    required CardStockStatus status,
    String? reason,
  }) {
    return guardFailures(() async {
      final dynamic result = await _client.rpc<dynamic>(
        'set_card_stock_status',
        params: setCardStockStatusParams(
          cardNo: cardNo,
          status: status,
          reason: reason,
        ),
      );
      return CardStock.fromJson(_asRow(result));
    });
  }

  /// Which printed cards a set of chip UIDs belong to, keyed by UID. Mirrors
  /// `findCardStockByUids`: used to label unknown taps "NO. 0004 · ..." -- a
  /// tap from a numbered card is most of what the desk sees once stock is in
  /// play, and "NO. 0004" is what the desk is holding, where a UID says
  /// nothing to a person.
  Future<Map<String, ({int cardNo, CardStockStatus status})>>
  findCardStockByUids(Iterable<String> uids) {
    return guardFailures(() async {
      final List<String> unique = uids
          .where((String uid) => uid.isNotEmpty)
          .toSet()
          .toList(growable: false);
      if (unique.isEmpty) {
        return <String, ({int cardNo, CardStockStatus status})>{};
      }

      final PostgrestList rows = await _client
          .from('card_stock')
          .select('card_uid, card_no, status')
          .inFilter('card_uid', unique);

      return <String, ({int cardNo, CardStockStatus status})>{
        for (final Map<String, dynamic> row in rows)
          if (row['card_uid'] != null)
            row['card_uid'] as String: (
              cardNo: (row['card_no'] as num).toInt(),
              status: CardStockStatus.fromDb(row['status'] as String),
            ),
      };
    });
  }

  /// Every member who holds a card, printed or not, and current members who
  /// hold none. Mirrors `listCardHolders`.
  Future<CardPage<CardHolder>> listCardHolders(CardHolderListQuery query) {
    return guardFailures(() async {
      PostgrestFilterBuilder<PostgrestList> request = _client
          .from(_holders)
          .select('*');

      if (query.status != CardHolderFilter.all) {
        request = request.eq('card_kind', query.status.name);
      }

      final String? search = cardHolderSearchFilter(query.q);
      if (search != null) {
        request = request.or(search);
      }

      final int from = (query.page - 1) * query.pageSize;
      final PostgrestResponse<PostgrestList> response = await request
          .order('full_name', ascending: true)
          // Names repeat, and without a unique final sort key the page
          // boundary is undefined: a member can land on two pages while
          // another lands on none.
          .order('member_id', ascending: true)
          .range(from, from + query.pageSize - 1)
          .count(CountOption.exact);

      return CardPage<CardHolder>(
        rows: response.data
            .map((Map<String, dynamic> row) => CardHolder.fromJson(row))
            .toList(growable: false),
        total: response.count,
        page: query.page,
        pageSize: query.pageSize,
      );
    });
  }

  /// A composite-returning RPC arrives as one JSON object.
  static Map<String, dynamic> _asRow(dynamic result) =>
      Map<String, dynamic>.from(result as Map<dynamic, dynamic>);
}

@riverpod
CardStockRepository cardStockRepository(Ref ref) {
  return CardStockRepository(ref.watch(supabaseClientProvider));
}
