// Staff door cards: the console's `assignStaffCard` / `revokeStaffCard`
// rules and copy, and who is offered the buttons.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/staff/staff_card.dart';
import 'package:logfitness_flutter/data/staff/staff_cards_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_detail_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

CurrentStaff _actor(StaffRole role, {String id = 'me'}) => CurrentStaff(
  staffId: id,
  orgId: 'org-1',
  orgName: 'Iron Temple',
  fullName: 'Me',
  email: 'me@example.com',
  role: role,
  branchIds: role == StaffRole.owner ? const <String>[] : const <String>['a'],
);

StaffMember _target(
  StaffRole role, {
  String id = 'x',
  List<String> branches = const <String>['a'],
}) => StaffMember(
  id: id,
  fullName: 'Target',
  email: 't@example.com',
  role: role,
  branchIds: branches,
  status: StaffStatus.active,
);

class _FakeStaffCardsRepository implements StaffCardsRepository {
  final List<Map<String, Object?>> assigned = <Map<String, Object?>>[];
  final List<Map<String, Object?>> revoked = <Map<String, Object?>>[];
  Object? error;

  @override
  Future<StaffCard> assignStaffCard({
    required String staffId,
    required String cardUid,
    bool replace = false,
  }) async {
    assigned.add(<String, Object?>{
      'staffId': staffId,
      'cardUid': cardUid,
      'replace': replace,
    });
    if (error != null) throw mapError(error!);
    return StaffCard(
      id: 'c',
      orgId: 'org-1',
      staffId: staffId,
      cardUid: cardUid,
      assignedAt: DateTime.utc(2026, 12, 10),
    );
  }

  @override
  Future<void> revokeStaffCard({
    required String staffId,
    required String reason,
  }) async {
    revoked.add(<String, Object?>{'staffId': staffId, 'reason': reason});
    if (error != null) throw mapError(error!);
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  late _FakeStaffCardsRepository cards;
  late ProviderContainer container;

  setUp(() {
    cards = _FakeStaffCardsRepository();
    container = ProviderContainer(
      overrides: [
        staffCardsRepositoryProvider.overrideWithValue(cards),
        staffDisplayProvider.overrideWith(
          (ref) async => _actor(StaffRole.owner),
        ),
      ],
    );
    container.listen<bool>(staffAdminProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  StaffAdmin admin() => container.read(staffAdminProvider.notifier);

  test('a bad UID is the console sentence, before any call', () async {
    final StaffAdminOutcome outcome = await admin().assignStaffCard(
      staffId: 'x',
      cardUid: '04:A3',
    );
    expect(
      (outcome as StaffAdminFailed).failure.message,
      'A card UID is 8 to 20 hex characters',
    );
    expect(cards.assigned, isEmpty);
  });

  test('the UID is normalised and the success copy is the console', () async {
    final StaffAdminOutcome outcome = await admin().assignStaffCard(
      staffId: 'x',
      cardUid: '04:a3:1b:2c',
      replace: true,
    );
    expect(cards.assigned.single, <String, Object?>{
      'staffId': 'x',
      'cardUid': '04A31B2C',
      'replace': true,
    });
    expect(
      (outcome as StaffAdminSucceeded).message,
      'Card assigned. Tapping it at the door now clocks them in or out.',
    );
  });

  test(
    '"Activate this person before giving them a card" reaches the screen',
    () async {
      cards.error = const PostgrestException(
        message: 'Activate this person before giving them a card',
        code: '23514',
      );
      final StaffAdminOutcome outcome = await admin().assignStaffCard(
        staffId: 'x',
        cardUid: '04A31B2C',
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'Activate this person before giving them a card',
      );
    },
  );

  test('a card live for someone else is the RPC sentence', () async {
    cards.error = const PostgrestException(
      message: 'That card is already assigned to a member',
      code: '23505',
    );
    final StaffAdminOutcome outcome = await admin().assignStaffCard(
      staffId: 'x',
      cardUid: '04A31B2C',
    );
    expect(
      (outcome as StaffAdminFailed).failure.message,
      'That card is already assigned to a member',
    );
  });

  test('revoking needs a reason', () async {
    StaffAdminOutcome outcome = await admin().revokeStaffCard(
      staffId: 'x',
      reason: '   ',
    );
    expect(
      (outcome as StaffAdminFailed).failure.message,
      'Say why the card is being revoked',
    );
    outcome = await admin().revokeStaffCard(staffId: 'x', reason: 'x' * 501);
    expect(
      (outcome as StaffAdminFailed).failure.message,
      'Keep the reason to 500 characters',
    );
    expect(cards.revoked, isEmpty);

    outcome = await admin().revokeStaffCard(
      staffId: 'x',
      reason: ' Lost card ',
    );
    expect(cards.revoked.single['reason'], 'Lost card');
    expect(
      (outcome as StaffAdminSucceeded).message,
      'Card revoked. The reader refuses it from now on.',
    );
  });

  test('who may card whom is the assign_staff_card rule', () {
    final CurrentStaff owner = _actor(StaffRole.owner);
    final CurrentStaff manager = _actor(StaffRole.manager);

    // An owner may card anyone, themselves included.
    expect(
      canManageStaffCard(owner, _target(StaffRole.owner, id: 'me')),
      isTrue,
    );
    expect(canManageStaffCard(owner, _target(StaffRole.manager)), isTrue);

    // A manager: front desk and trainers at a shared branch only.
    expect(canManageStaffCard(manager, _target(StaffRole.frontDesk)), isTrue);
    expect(canManageStaffCard(manager, _target(StaffRole.trainer)), isTrue);
    expect(
      canManageStaffCard(
        manager,
        _target(StaffRole.trainer, branches: const <String>['b']),
      ),
      isFalse,
    );
    expect(canManageStaffCard(manager, _target(StaffRole.manager)), isFalse);
    expect(canManageStaffCard(manager, _target(StaffRole.owner)), isFalse);
    expect(
      canManageStaffCard(manager, _target(StaffRole.manager, id: 'me')),
      isFalse,
    );

    // Front desk and trainers are never offered it.
    expect(
      canManageStaffCard(
        _actor(StaffRole.frontDesk),
        _target(StaffRole.trainer),
      ),
      isFalse,
    );
  });

  test('lastClockInLabel is the console wording', () {
    final DateTime today = DateTime.utc(2026, 12, 10);
    expect(lastClockInLabel(today, today), 'Today');
    expect(lastClockInLabel(DateTime.utc(2026, 12, 9), today), 'Yesterday');
    expect(lastClockInLabel(DateTime.utc(2026, 12, 1), today), '9 days ago');
  });

  test('hoursAndMinutes is the console wording', () {
    expect(hoursAndMinutes(45), '45 min');
    expect(hoursAndMinutes(120), '2 h');
    expect(hoursAndMinutes(135), '2 h 15 min');
  });
}
