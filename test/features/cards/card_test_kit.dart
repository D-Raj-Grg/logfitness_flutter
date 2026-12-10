// Shared fakes and builders for the cards tests.
//
// Hand-written fakes (`implements` + a throwing `noSuchMethod`), no mocktail --
// the project's rule -- so a method a test did not expect to be called fails
// loudly instead of returning null. `Override` is not exported by
// flutter_riverpod 3.1.0, so overrides stay untyped literals at the call site.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/data/members/member_card.dart';
import 'package:logfitness_flutter/data/members/member_cards_repository.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// A printed card as the overview view returns it.
CardStockOverview stockRow(
  int cardNo, {
  String? cardUid,
  CardStockStatus status = CardStockStatus.free,
  CardStockEffectiveStatus? effective,
  String? statusReason,
  CardStockHolderKind? holderKind,
  String? memberId,
  String? memberCode,
  String? holderName,
  DateTime? assignedAt,
}) {
  return CardStockOverview(
    id: 'stock-$cardNo',
    orgId: 'org-1',
    cardNo: cardNo,
    cardNoText: cardNo.toString().padLeft(4, '0'),
    cardUid: cardUid,
    status: status,
    statusReason: statusReason,
    createdAt: DateTime.utc(2026, 11, 8),
    updatedAt: DateTime.utc(2026, 11, 8),
    holderKind: holderKind,
    effectiveStatus:
        effective ??
        switch (status) {
          CardStockStatus.free => CardStockEffectiveStatus.free,
          CardStockStatus.lost => CardStockEffectiveStatus.lost,
          CardStockStatus.retired => CardStockEffectiveStatus.retired,
        },
    memberId: memberId,
    memberCode: memberCode,
    holderName: holderName,
    assignedAt: assignedAt,
  );
}

/// A card held by member [memberId].
CardStockOverview heldRow(int cardNo, {String memberId = 'm-1'}) => stockRow(
  cardNo,
  cardUid: '04A31B2C',
  effective: CardStockEffectiveStatus.assigned,
  holderKind: CardStockHolderKind.member,
  memberId: memberId,
  memberCode: 'M00012',
  holderName: 'Sita Rai',
  assignedAt: DateTime.utc(2026, 11, 9, 6),
);

CardHolder holderRow(
  String memberId,
  String name, {
  CardHolderKind kind = CardHolderKind.printed,
  int? cardNo,
  String? cardUid,
}) {
  return CardHolder(
    memberId: memberId,
    orgId: 'org-1',
    homeBranchId: 'branch-1',
    fullName: name,
    memberCode: 'M${memberId.padLeft(5, '0')}',
    phone: '98000$memberId',
    memberStatus: MemberStatus.active,
    cardUid: cardUid,
    cardSince: kind == CardHolderKind.none ? null : DateTime.utc(2026, 11, 9),
    cardNo: kind == CardHolderKind.printed ? (cardNo ?? 4) : null,
    cardNoText: kind == CardHolderKind.printed
        ? (cardNo ?? 4).toString().padLeft(4, '0')
        : null,
    cardKind: kind,
  );
}

MemberOverview memberOverview(String id, String name, {int? cardNo}) {
  return MemberOverview(
    id: id,
    orgId: 'org-1',
    homeBranchId: 'branch-1',
    homeBranchName: 'Main',
    memberCode: 'M${id.padLeft(5, '0')}',
    fullName: name,
    phone: '98000$id',
    status: MemberStatus.active,
    joinedOn: DateTime.utc(2026, 1, 1),
    duePaisa: 0,
    hasMembershipHistory: true,
    cardNo: cardNo,
  );
}

UnassignedCardScan scan(String id, String uid, {int taps = 1}) =>
    UnassignedCardScan(
      id: id,
      orgId: 'org-1',
      cardUid: uid,
      lastSeenAt: DateTime.utc(2026, 12, 10, 6),
      scanCount: taps,
      deviceName: 'Front door',
    );

CardStock stockTableRow(int cardNo) => CardStock(
  id: 'stock-$cardNo',
  orgId: 'org-1',
  cardNo: cardNo,
  status: CardStockStatus.free,
  createdAt: DateTime.utc(2026, 11, 8),
  updatedAt: DateTime.utc(2026, 11, 8),
);

/// The card stock repository, scripted.
class FakeCardStockRepository implements CardStockRepository {
  FakeCardStockRepository({
    this.stock = const <CardStockOverview>[],
    this.holders = const <CardHolder>[],
    this.nextFree = 131,
  });

  List<CardStockOverview> stock;
  List<CardHolder> holders;
  int nextFree;

  /// Set to make the next write (or every read, if [failReads]) throw.
  Object? writeError;
  Object? readError;

  /// When set, the writes wait for it, as on a real network.
  Completer<void>? gate;

  final List<CardStockListQuery> stockQueries = <CardStockListQuery>[];
  final List<CardHolderListQuery> holderQueries = <CardHolderListQuery>[];
  final List<Map<String, Object?>> links = <Map<String, Object?>>[];
  final List<Map<String, Object?>> assigns = <Map<String, Object?>>[];
  final List<Map<String, Object?>> statuses = <Map<String, Object?>>[];
  final List<int> lookups = <int>[];

  @override
  Future<CardPage<CardStockOverview>> listCardStock(
    CardStockListQuery query,
  ) async {
    stockQueries.add(query);
    if (readError != null) {
      throw readError!;
    }
    final int from = (query.page - 1) * query.pageSize;
    return CardPage<CardStockOverview>(
      rows: stock.skip(from).take(query.pageSize).toList(),
      total: stock.length,
      page: query.page,
      pageSize: query.pageSize,
    );
  }

  @override
  Future<CardPage<CardHolder>> listCardHolders(
    CardHolderListQuery query,
  ) async {
    holderQueries.add(query);
    if (readError != null) {
      throw readError!;
    }
    final int from = (query.page - 1) * query.pageSize;
    return CardPage<CardHolder>(
      rows: holders.skip(from).take(query.pageSize).toList(),
      total: holders.length,
      page: query.page,
      pageSize: query.pageSize,
    );
  }

  @override
  Future<CardStockOverview?> getCardStockByNo(int cardNo) async {
    lookups.add(cardNo);
    if (readError != null) {
      throw readError!;
    }
    for (final CardStockOverview row in stock) {
      if (row.cardNo == cardNo) {
        return row;
      }
    }
    return null;
  }

  @override
  Future<int> nextFreeCardNo() async => nextFree;

  @override
  Future<Map<String, ({int cardNo, CardStockStatus status})>>
  findCardStockByUids(Iterable<String> uids) async {
    return <String, ({int cardNo, CardStockStatus status})>{
      for (final CardStockOverview row in stock)
        if (row.cardUid != null && uids.contains(row.cardUid))
          row.cardUid!: (cardNo: row.cardNo, status: row.status),
    };
  }

  @override
  Future<CardStock> linkCardStockUid({
    required int cardNo,
    required String cardUid,
  }) async {
    links.add(<String, Object?>{'cardNo': cardNo, 'cardUid': cardUid});
    await gate?.future;
    if (writeError != null) {
      throw writeError!;
    }
    return stockTableRow(cardNo);
  }

  @override
  Future<MemberCard> assignCardStockToMember({
    required String memberId,
    required int cardNo,
    String? cardUid,
    bool replace = false,
  }) async {
    assigns.add(<String, Object?>{
      'memberId': memberId,
      'cardNo': cardNo,
      'cardUid': cardUid,
      'replace': replace,
    });
    await gate?.future;
    if (writeError != null) {
      throw writeError!;
    }
    return MemberCard(
      id: 'card-1',
      orgId: 'org-1',
      memberId: memberId,
      cardUid: cardUid ?? '04A31B2C',
      assignedAt: DateTime.utc(2026, 12, 10),
    );
  }

  @override
  Future<CardStock> setCardStockStatus({
    required int cardNo,
    required CardStockStatus status,
    String? reason,
  }) async {
    statuses.add(<String, Object?>{
      'cardNo': cardNo,
      'status': status,
      'reason': reason,
    });
    await gate?.future;
    if (writeError != null) {
      throw writeError!;
    }
    return stockTableRow(cardNo);
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// The member side: who holds what, and the older uid-only assignment.
class FakeMemberCardsRepository implements MemberCardsRepository {
  FakeMemberCardsRepository({this.live = const <String, MemberCard>{}});

  final Map<String, MemberCard> live;
  Object? error;
  final List<Map<String, Object?>> assigned = <Map<String, Object?>>[];
  final List<Map<String, Object?>> revoked = <Map<String, Object?>>[];

  @override
  Future<MemberCard?> liveCard(String memberId) async => live[memberId];

  @override
  Future<MemberCard> assign({
    required String memberId,
    required String cardUid,
    bool replace = false,
  }) async {
    assigned.add(<String, Object?>{
      'memberId': memberId,
      'cardUid': cardUid,
      'replace': replace,
    });
    if (error != null) {
      throw error!;
    }
    return MemberCard(
      id: 'card-2',
      orgId: 'org-1',
      memberId: memberId,
      cardUid: cardUid,
      assignedAt: DateTime.utc(2026, 12, 10),
    );
  }

  @override
  Future<void> revoke({
    required String memberId,
    required String reason,
  }) async {
    revoked.add(<String, Object?>{'memberId': memberId, 'reason': reason});
    if (error != null) {
      throw error!;
    }
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// The check-in box's member search, scripted.
class FakeMembersSearch implements MembersRepository {
  FakeMembersSearch(this.members);

  final List<MemberOverview> members;
  final List<String> terms = <String>[];

  @override
  Future<List<MemberOverview>> searchMembersForCheckIn(
    String term, {
    int limit = 8,
  }) async {
    terms.add(term);
    return members
        .where(
          (MemberOverview m) =>
              m.fullName.toLowerCase().contains(term.toLowerCase()),
        )
        .toList();
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// A container with the card world faked. The override list is written out in
/// both helpers below rather than shared: `Override` is not exported by
/// flutter_riverpod 3.1.0, so a list built elsewhere cannot be typed.
ProviderContainer cardContainer({
  FakeCardStockRepository? stock,
  FakeMemberCardsRepository? memberCards,
  FakeMembersSearch? members,
  List<UnassignedCardScan> scans = const <UnassignedCardScan>[],
  Set<StaffCapability>? capabilities,
}) {
  final ProviderContainer container = ProviderContainer(
    // Riverpod 3 retries a failed provider with backoff. A test that wants to
    // see the failure must not wait for ten attempts of it.
    retry: (int retryCount, Object error) => null,
    overrides: [
      cardStockRepositoryProvider.overrideWithValue(
        stock ?? FakeCardStockRepository(),
      ),
      memberCardsRepositoryProvider.overrideWithValue(
        memberCards ?? FakeMemberCardsRepository(),
      ),
      membersRepositoryProvider.overrideWithValue(
        members ?? FakeMembersSearch(const <MemberOverview>[]),
      ),
      unassignedCardScansProvider.overrideWith((Ref ref) async => scans),
      staffCapabilitiesProvider.overrideWithValue(
        capabilities ?? capabilitiesFor(StaffRole.frontDesk),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// [child] in a themed app, as a phone-sized screen, with the card world
/// faked.
Widget cardsApp({
  required Widget child,
  FakeCardStockRepository? stock,
  FakeMemberCardsRepository? memberCards,
  FakeMembersSearch? members,
  List<UnassignedCardScan> scans = const <UnassignedCardScan>[],
  Set<StaffCapability>? capabilities,
  Set<String> writableBranchIds = const <String>{'branch-1'},
}) {
  return ProviderScope(
    retry: (int retryCount, Object error) => null,
    overrides: [
      cardStockRepositoryProvider.overrideWithValue(
        stock ?? FakeCardStockRepository(),
      ),
      memberCardsRepositoryProvider.overrideWithValue(
        memberCards ?? FakeMemberCardsRepository(),
      ),
      membersRepositoryProvider.overrideWithValue(
        members ?? FakeMembersSearch(const <MemberOverview>[]),
      ),
      unassignedCardScansProvider.overrideWith((Ref ref) async => scans),
      staffCapabilitiesProvider.overrideWithValue(
        capabilities ?? capabilitiesFor(StaffRole.frontDesk),
      ),
      writableBranchIdsProvider.overrideWithValue(writableBranchIds),
      activeStaffDestinationProvider.overrideWith(FakeActiveDestination.new),
    ],
    child: MaterialApp(
      theme: appLightTheme,
      home: Scaffold(body: child),
    ),
  );
}

/// The shell's "which destination is on screen", drivable from a test.
class FakeActiveDestination extends ActiveStaffDestination {
  @override
  String build() => 'members';

  void go(String id) => state = id;
}

/// What a sheet resolved to once it closed. `closed` tells "backed out" (null
/// message) from "never closed".
class SheetResult {
  String? message;
  bool closed = false;
}

/// A button that opens [open] the way the real screens do, so a sheet's
/// `Navigator.pop(message)` has a route to pop and the test can read what it
/// resolved to.
Widget sheetLauncher(
  Future<String?> Function(BuildContext context) open,
  SheetResult result,
) {
  return Builder(
    builder: (BuildContext context) => Center(
      child: FilledButton(
        key: const ValueKey<String>('open-sheet'),
        onPressed: () async {
          final String? message = await open(context);
          result
            ..message = message
            ..closed = true;
        },
        child: const Text('open'),
      ),
    ),
  );
}

/// A phone-sized screen, reset when the test ends.
void usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
