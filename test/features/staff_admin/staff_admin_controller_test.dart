// Staff administration actions: the console's `inviteStaff`,
// `setStaffStatus` and `updateStaffAssignment`, rule for rule.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/notifications/notification_template.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String _branchA = '11111111-1111-4111-8111-111111111111';
const String _branchB = '22222222-2222-4222-8222-222222222222';

CurrentStaff _actor(
  StaffRole role, {
  List<String> branches = const <String>[_branchA],
}) => CurrentStaff(
  staffId: 'me',
  orgId: 'org-1',
  orgName: 'Iron Temple',
  fullName: 'Me',
  email: 'me@example.com',
  role: role,
  branchIds: role == StaffRole.owner ? const <String>[] : branches,
);

StaffRoleOption _role(String id, StaffRole base, {bool system = true}) =>
    StaffRoleOption(id: id, name: 'Role $id', baseRole: base, isSystem: system);

final List<StaffRoleOption> _roles = <StaffRoleOption>[
  _role('r-owner', StaffRole.owner),
  _role('r-manager', StaffRole.manager),
  _role('r-fd', StaffRole.frontDesk),
  _role('r-trainer', StaffRole.trainer),
  _role('r-senior-fd', StaffRole.frontDesk, system: false),
  _role('r-area-manager', StaffRole.manager, system: false),
];

/// The built-in role id for [base], as the pickers would send it.
String _roleIdFor(StaffRole base) => switch (base) {
  StaffRole.owner => 'r-owner',
  StaffRole.manager => 'r-manager',
  StaffRole.frontDesk => 'r-fd',
  StaffRole.trainer => 'r-trainer',
};

class _FakeStaffRepository implements StaffRepository {
  final List<Map<String, Object?>> inserts = <Map<String, Object?>>[];
  final List<Map<String, Object?>> statusWrites = <Map<String, Object?>>[];
  final List<Map<String, Object?>> assignmentWrites = <Map<String, Object?>>[];
  Object? insertError;
  StaffStatusTarget? statusTarget = (role: StaffRole.frontDesk, linked: true);
  StaffRole? role = StaffRole.frontDesk;
  int rowsChanged = 1;

  @override
  Future<String> inviteStaff({
    required String orgId,
    required String fullName,
    required String email,
    String? phone,
    required StaffRole role,
    required String roleId,
    required List<String> branchIds,
    required String invitedBy,
  }) async {
    inserts.add(<String, Object?>{
      'orgId': orgId,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'role': role,
      'roleId': roleId,
      'branchIds': branchIds,
      'invitedBy': invitedBy,
    });
    if (insertError != null) throw mapError(insertError!);
    return 'new-staff';
  }

  /// Roles by id; a role not here "no longer exists".
  Map<String, StaffRoleOption> roles = <String, StaffRoleOption>{
    for (final StaffRoleOption r in _roles) r.id: r,
  };

  @override
  Future<StaffRoleOption?> getStaffRole(String roleId) async => roles[roleId];

  @override
  Future<StaffStatusTarget?> readStatusTarget(String id) async => statusTarget;

  @override
  Future<StaffRole?> readRole(String id) async => role;

  @override
  Future<int> setStaffStatus(String id, StaffStatus status) async {
    statusWrites.add(<String, Object?>{'id': id, 'status': status});
    return rowsChanged;
  }

  @override
  Future<int> updateStaffAssignment(
    String id, {
    required String roleId,
    required StaffRole role,
    required List<String> branchIds,
  }) async {
    assignmentWrites.add(<String, Object?>{
      'id': id,
      'roleId': roleId,
      'role': role,
      'branchIds': branchIds,
    });
    return rowsChanged;
  }

  bool trashedEmail = false;

  @override
  Future<bool> emailIsInTrash(String email) async => trashedEmail;

  StaffTrashTarget? trashTarget = (
    fullName: 'Asha Rai',
    role: StaffRole.frontDesk,
    branchIds: const <String>[_branchA],
    trashed: false,
  );
  final List<Map<String, Object?>> trashWrites = <Map<String, Object?>>[];
  final List<String> hardDeletes = <String>[];
  Object? deleteError;

  @override
  Future<StaffTrashTarget?> readTrashTarget(String id) async => trashTarget;

  @override
  Future<int> setTrashed(String id, {required bool trashed}) async {
    trashWrites.add(<String, Object?>{'id': id, 'trashed': trashed});
    return rowsChanged;
  }

  @override
  Future<int> deleteForever(String id) async {
    if (deleteError != null) throw mapError(deleteError!);
    hardDeletes.add(id);
    return rowsChanged;
  }

  final List<Map<String, String>> passwordResets = <Map<String, String>>[];
  Object? resetError;
  StaffPasswordResetOutcome resetOutcome =
      StaffPasswordResetOutcome.accountCreated;

  @override
  Future<StaffPasswordReset> resetStaffPassword(
    String staffId,
    String password,
  ) async {
    passwordResets.add(<String, String>{'id': staffId, 'password': password});
    if (resetError != null) throw resetError!;
    return StaffPasswordReset(resetOutcome, 'Account created.');
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeNotificationsRepository implements NotificationsRepository {
  final List<Map<String, Object?>> enqueued = <Map<String, Object?>>[];
  NotificationStatus? status = NotificationStatus.queued;
  Object? enqueueError;
  NotificationTemplatePreview? template = const NotificationTemplatePreview(
    templateId: null,
    subject: 'Join {{gym_name}}',
    body: 'Hi {{name}}, sign up with {{email}}.',
  );

  @override
  Future<NotificationTemplatePreview?> previewNotificationTemplate(
    String orgId,
    NotificationEvent event,
    NotificationChannel channel,
    String locale,
  ) async => template;

  @override
  Future<String> enqueueNotification({
    required NotificationChannel channel,
    required NotificationEvent event,
    required String to,
    required String body,
    String? subject,
    String? memberId,
    String? staffId,
    String? branchId,
    String? dedupeKey,
    String? visitorId,
  }) async {
    if (enqueueError != null) throw enqueueError!;
    enqueued.add(<String, Object?>{
      'channel': channel,
      'event': event,
      'to': to,
      'subject': subject,
      'body': body,
      'staffId': staffId,
      'dedupeKey': dedupeKey,
    });
    return 'message-1';
  }

  @override
  Future<NotificationStatus?> notificationStatus(String notificationId) async =>
      status;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  late _FakeStaffRepository staff;
  late _FakeNotificationsRepository notifications;
  late ProviderContainer container;

  void boot(CurrentStaff actor) {
    container = ProviderContainer(
      overrides: [
        staffRepositoryProvider.overrideWithValue(staff),
        notificationsRepositoryProvider.overrideWithValue(notifications),
        staffDisplayProvider.overrideWith((ref) async => actor),
      ],
    );
    container.listen<bool>(staffAdminProvider, (_, _) {});
  }

  setUp(() {
    staff = _FakeStaffRepository();
    notifications = _FakeNotificationsRepository();
  });

  tearDown(() => container.dispose());

  StaffAdmin admin() => container.read(staffAdminProvider.notifier);

  Future<StaffAdminOutcome> invite({
    StaffRole role = StaffRole.frontDesk,
    List<String> branches = const <String>[_branchA],
    String email = '  Asha@Example.com ',
  }) => admin().inviteStaff(
    fullName: ' Asha Rai ',
    email: email,
    phone: '',
    roleId: _roleIdFor(role),
    role: role,
    branchIds: branches,
  );

  group('inviteStaff', () {
    test('a manager cannot invite an owner or a manager', () async {
      boot(_actor(StaffRole.manager));
      for (final StaffRole role in <StaffRole>[
        StaffRole.owner,
        StaffRole.manager,
      ]) {
        final StaffAdminOutcome outcome = await invite(
          role: role,
          branches: role == StaffRole.owner
              ? const <String>[]
              : const <String>[_branchA],
        );
        expect(outcome, isA<StaffAdminFailed>());
        expect(
          (outcome as StaffAdminFailed).fieldErrors[StaffField.role],
          'You cannot give someone that role.',
        );
      }
      expect(staff.inserts, isEmpty);
    });

    test('inserts the console columns and queues the deduped email', () async {
      boot(_actor(StaffRole.owner));
      final StaffAdminOutcome outcome = await invite();

      expect(staff.inserts.single, <String, Object?>{
        'orgId': 'org-1',
        'fullName': 'Asha Rai',
        'email': 'asha@example.com',
        'phone': null,
        'role': StaffRole.frontDesk,
        'roleId': 'r-fd',
        'branchIds': <String>[_branchA],
        'invitedBy': 'me',
      });
      expect(notifications.enqueued.single, <String, Object?>{
        'channel': NotificationChannel.email,
        'event': NotificationEvent.staffInvite,
        'to': 'asha@example.com',
        'subject': 'Join Iron Temple',
        'body': 'Hi Asha Rai, sign up with asha@example.com.',
        'staffId': 'new-staff',
        'dedupeKey': 'staff_invite:new-staff',
      });
      expect(
        (outcome as StaffAdminSucceeded).message,
        'Asha Rai was invited and an email is on its way to asha@example.com.',
      );
    });

    test('a skipped email says they can sign up instead', () async {
      boot(_actor(StaffRole.owner));
      notifications.status = NotificationStatus.skipped;
      final StaffAdminOutcome outcome = await invite();
      expect(
        (outcome as StaffAdminSucceeded).message,
        'Asha Rai was added as Invited. No email went out (this gym has no '
        'email set up), so tell them to sign up with asha@example.com, or use '
        'Activate on their record to set a password.',
      );
    });

    test('a failed enqueue never rolls back the invitation', () async {
      boot(_actor(StaffRole.owner));
      notifications.enqueueError = const PostgrestException(
        message: 'boom',
        code: 'XX000',
      );
      final StaffAdminOutcome outcome = await invite();
      expect(staff.inserts, hasLength(1));
      expect(
        (outcome as StaffAdminSucceeded).message,
        'Asha Rai was added as Invited. No email went out (this gym has no '
        'email set up), so tell them to sign up with asha@example.com, or use '
        'Activate on their record to set a password.',
      );
    });

    test('no template falls back to the console subject', () async {
      boot(_actor(StaffRole.owner));
      notifications.template = null;
      await invite();
      expect(
        notifications.enqueued.single['subject'],
        'You have been invited to Iron Temple',
      );
    });

    test('a duplicate email is the console sentence', () async {
      boot(_actor(StaffRole.owner));
      staff.insertError = const PostgrestException(
        message:
            'duplicate key value violates unique constraint "staff_org_email_key"',
        code: '23505',
      );
      final StaffAdminOutcome outcome = await invite();
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'Someone with that email address is already on your team.',
      );
      expect(notifications.enqueued, isEmpty);
    });

    test('an RLS refusal reaches the screen as a refusal', () async {
      boot(_actor(StaffRole.manager));
      staff.insertError = const PostgrestException(
        message: 'new row violates row-level security policy for table "staff"',
        code: '42501',
      );
      final StaffAdminOutcome outcome = await invite();
      final AppFailure failure = (outcome as StaffAdminFailed).failure;
      expect(failure.isRefusal, isTrue);
      expect(failure.message, mapError(staff.insertError!).message);
    });

    test('form rules are the schema, before any write', () async {
      boot(_actor(StaffRole.owner));
      final StaffAdminOutcome outcome = await admin().inviteStaff(
        fullName: ' ',
        email: 'nope',
        phone: '',
        roleId: null,
        role: StaffRole.trainer,
        branchIds: const <String>[_branchA, _branchB],
      );
      expect((outcome as StaffAdminFailed).fieldErrors, <String, String>{
        StaffField.fullName: 'Name is required',
        StaffField.email: 'Enter a valid email address',
        StaffField.role: 'Pick a role',
        StaffField.branchIds: 'Assign exactly one branch',
      });
      expect(staff.inserts, isEmpty);
    });
  });

  group('setStaffStatus', () {
    test('deactivating yourself is refused before any read', () async {
      boot(_actor(StaffRole.owner));
      final StaffAdminOutcome outcome = await admin().setStaffStatus(
        'me',
        StaffStatus.inactive,
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'You cannot change your own status.',
      );
      expect(staff.statusWrites, isEmpty);
    });

    test('a manager cannot change an owner', () async {
      boot(_actor(StaffRole.manager));
      staff.statusTarget = (role: StaffRole.owner, linked: true);
      final StaffAdminOutcome outcome = await admin().setStaffStatus(
        'boss',
        StaffStatus.inactive,
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'Only an owner can change another owner.',
      );
      expect(staff.statusWrites, isEmpty);
    });

    test('reactivating someone who never signed up lands on invited', () async {
      boot(_actor(StaffRole.owner));
      staff.statusTarget = (role: StaffRole.trainer, linked: false);
      final StaffAdminOutcome outcome = await admin().setStaffStatus(
        'x',
        StaffStatus.active,
      );
      expect((outcome as StaffAdminSucceeded).message, 'Updated.');
      expect(staff.statusWrites.single['status'], StaffStatus.invited);
    });

    test('zero rows changed is not a success', () async {
      boot(_actor(StaffRole.manager));
      staff.rowsChanged = 0;
      final StaffAdminOutcome outcome = await admin().setStaffStatus(
        'x',
        StaffStatus.inactive,
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'That staff member could not be updated.',
      );
    });

    test('a missing row is not found', () async {
      boot(_actor(StaffRole.owner));
      staff.statusTarget = null;
      final StaffAdminOutcome outcome = await admin().setStaffStatus(
        'x',
        StaffStatus.inactive,
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'That staff member could not be found.',
      );
    });
  });

  group('inviteStaff with Activate now (2026-12-17)', () {
    Future<StaffAdminOutcome> activate({
      String password = 'correct-horse',
      String confirm = 'correct-horse',
    }) => admin().inviteStaff(
      fullName: ' Asha Rai ',
      email: 'asha@example.com',
      phone: '',
      roleId: 'r-fd',
      role: StaffRole.frontDesk,
      branchIds: const <String>[_branchA],
      activate: true,
      password: password,
      confirm: confirm,
    );

    test('a bad password is a field error and nothing is written', () async {
      boot(_actor(StaffRole.owner));
      final StaffAdminOutcome outcome = await activate(
        password: 'short',
        confirm: 'other',
      );
      final StaffAdminFailed failed = outcome as StaffAdminFailed;
      expect(failed.fieldErrors[StaffField.password], isNotNull);
      expect(failed.fieldErrors[StaffField.confirm], 'Passwords do not match');
      expect(staff.inserts, isEmpty);
    });

    test('adds them, sets the password, sends no invite email', () async {
      boot(_actor(StaffRole.owner));
      final StaffAdminOutcome outcome = await activate();
      expect(staff.inserts, hasLength(1));
      expect(staff.passwordResets.single, <String, String>{
        'id': 'new-staff',
        'password': 'correct-horse',
      });
      expect(notifications.enqueued, isEmpty);
      final StaffAdminSucceeded ok = outcome as StaffAdminSucceeded;
      expect(ok.sticky, isFalse);
      expect(ok.message, contains('Asha Rai is active'));
    });

    test('a failed activation keeps the row and says so, sticky', () async {
      boot(_actor(StaffRole.owner));
      staff.resetError = const AppFailure(FailureKind.unknown, 'No luck.');
      final StaffAdminSucceeded ok = await activate() as StaffAdminSucceeded;
      expect(staff.inserts, hasLength(1));
      expect(ok.sticky, isTrue);
      expect(ok.message, contains('added as Invited, but could not be'));
    });

    test('an existing account is linked, not given the password', () async {
      boot(_actor(StaffRole.owner));
      staff.resetOutcome = StaffPasswordResetOutcome.linkedResetEmailSent;
      final StaffAdminSucceeded ok = await activate() as StaffAdminSucceeded;
      expect(ok.sticky, isTrue);
      expect(ok.message, endsWith('The password you typed was not applied.'));
    });

    test('a trashed email points to Restore', () async {
      boot(_actor(StaffRole.owner));
      staff
        ..insertError = const PostgrestException(message: 'dup', code: '23505')
        ..trashedEmail = true;
      final StaffAdminOutcome outcome = await activate();
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'That email belongs to someone in the trash. Restore them from the '
        'trash instead.',
      );
    });
  });

  group('trash (2026-12-18)', () {
    test('a manager moves a front desk at their branch to the trash', () async {
      boot(_actor(StaffRole.manager));
      final StaffAdminOutcome outcome = await admin().trashStaff('them');
      expect(outcome, isA<StaffAdminSucceeded>());
      expect(staff.trashWrites.single, <String, Object?>{
        'id': 'them',
        'trashed': true,
      });
    });

    test('nobody trashes themselves', () async {
      boot(_actor(StaffRole.owner));
      final StaffAdminOutcome outcome = await admin().trashStaff('me');
      expect(outcome, isA<StaffAdminFailed>());
      expect(staff.trashWrites, isEmpty);
    });

    test(
      'a manager cannot trash a peer, or someone at another branch',
      () async {
        boot(_actor(StaffRole.manager));
        staff.trashTarget = (
          fullName: 'Peer',
          role: StaffRole.manager,
          branchIds: const <String>[_branchA],
          trashed: false,
        );
        expect(await admin().trashStaff('peer'), isA<StaffAdminFailed>());
        staff.trashTarget = (
          fullName: 'Far',
          role: StaffRole.frontDesk,
          branchIds: const <String>[_branchB],
          trashed: false,
        );
        expect(await admin().restoreStaff('far'), isA<StaffAdminFailed>());
        expect(staff.trashWrites, isEmpty);
      },
    );

    test('restore takes them out of the trash', () async {
      boot(_actor(StaffRole.owner));
      staff.trashTarget = (
        fullName: 'Asha Rai',
        role: StaffRole.frontDesk,
        branchIds: const <String>[_branchA],
        trashed: true,
      );
      final StaffAdminOutcome outcome = await admin().restoreStaff('them');
      expect((outcome as StaffAdminSucceeded).message, 'Asha Rai restored.');
      expect(staff.trashWrites.single['trashed'], isFalse);
    });

    test('delete forever: owners only, from the trash only', () async {
      boot(_actor(StaffRole.manager));
      expect(await admin().deleteStaffForever('them'), isA<StaffAdminFailed>());
      container.dispose();
      boot(_actor(StaffRole.owner));
      final StaffAdminFailed notTrashed =
          await admin().deleteStaffForever('them') as StaffAdminFailed;
      expect(notTrashed.failure.message, 'Move them to the trash first.');
      expect(staff.hardDeletes, isEmpty);
    });

    test('someone with history stays in the trash', () async {
      boot(_actor(StaffRole.owner));
      staff
        ..trashTarget = (
          fullName: 'Asha Rai',
          role: StaffRole.frontDesk,
          branchIds: const <String>[_branchA],
          trashed: true,
        )
        ..deleteError = const PostgrestException(
          message: 'violates foreign key constraint',
          code: '23503',
        );
      final StaffAdminFailed failed =
          await admin().deleteStaffForever('them') as StaffAdminFailed;
      expect(failed.failure.message, startsWith('Asha Rai has history here'));
    });
  });

  group('updateStaffAssignment', () {
    test('a manager cannot promote to manager', () async {
      boot(_actor(StaffRole.manager));
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: _roleIdFor(StaffRole.manager),
        role: StaffRole.manager,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminFailed).fieldErrors[StaffField.role],
        'You cannot give someone that role.',
      );
    });

    test('yourself is refused', () async {
      boot(_actor(StaffRole.owner));
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'me',
        roleId: _roleIdFor(StaffRole.owner),
        role: StaffRole.owner,
        branchIds: const <String>[],
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'You cannot change your own role or branches here.',
      );
    });

    test('a manager can only assign branches they work at', () async {
      boot(_actor(StaffRole.manager));
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: _roleIdFor(StaffRole.trainer),
        role: StaffRole.trainer,
        branchIds: const <String>[_branchB],
      );
      expect(
        (outcome as StaffAdminFailed).fieldErrors[StaffField.branchIds],
        'You can only assign branches you work at.',
      );
      expect(staff.assignmentWrites, isEmpty);
    });

    test('a manager cannot reassign another manager', () async {
      boot(_actor(StaffRole.manager));
      staff.role = StaffRole.manager;
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: _roleIdFor(StaffRole.trainer),
        role: StaffRole.trainer,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'You cannot reassign another manager.',
      );
      expect(staff.assignmentWrites, isEmpty);
    });

    test('a different base role waits for their next sign-in', () async {
      boot(_actor(StaffRole.owner));
      staff.role = StaffRole.frontDesk;
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: _roleIdFor(StaffRole.trainer),
        role: StaffRole.trainer,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminSucceeded).message,
        'Saved. It takes effect the next time they sign in.',
      );
    });

    test('a role on the same base applies on their next page load', () async {
      boot(_actor(StaffRole.owner));
      staff.role = StaffRole.frontDesk;
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: 'r-senior-fd',
        role: StaffRole.frontDesk,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminSucceeded).message,
        'Saved. Their new permissions apply on their next page load.',
      );
    });

    test('saved, and zero rows is a refusal', () async {
      boot(_actor(StaffRole.owner));
      StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: _roleIdFor(StaffRole.manager),
        role: StaffRole.manager,
        branchIds: const <String>[_branchA, _branchB],
      );
      expect(
        (outcome as StaffAdminSucceeded).message,
        'Saved. It takes effect the next time they sign in.',
      );

      staff.rowsChanged = 0;
      outcome = await admin().updateStaffAssignment(
        'x',
        roleId: _roleIdFor(StaffRole.trainer),
        role: StaffRole.trainer,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'That staff member could not be updated.',
      );
    });

    test(
      'a guard-trigger sentence is shown as the database wrote it',
      () async {
        boot(_actor(StaffRole.owner));
        container.dispose();
        final _ThrowingStaffRepository throwing = _ThrowingStaffRepository(
          const PostgrestException(
            message: 'Front desk and trainers work at exactly one branch.',
            code: '23514',
          ),
        );
        container = ProviderContainer(
          overrides: [
            staffRepositoryProvider.overrideWithValue(throwing),
            notificationsRepositoryProvider.overrideWithValue(notifications),
            staffDisplayProvider.overrideWith(
              (ref) async => _actor(StaffRole.owner),
            ),
          ],
        );
        container.listen<bool>(staffAdminProvider, (_, _) {});
        final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
          'x',
          roleId: _roleIdFor(StaffRole.trainer),
          role: StaffRole.trainer,
          branchIds: const <String>[_branchA],
        );
        expect(
          (outcome as StaffAdminFailed).failure.message,
          'Front desk and trainers work at exactly one branch.',
        );
      },
    );
  });

  group('gym roles (staff_roles, 2026-12-10)', () {
    test('a manager cannot hand out a custom role built on manager', () async {
      boot(_actor(StaffRole.manager));
      // The form claims front desk; the role read back says manager.
      StaffAdminOutcome outcome = await admin().inviteStaff(
        fullName: 'Asha',
        email: 'a@example.com',
        phone: '',
        roleId: 'r-area-manager',
        role: StaffRole.frontDesk,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminFailed).fieldErrors[StaffField.role],
        'That role has changed. Reload the page and pick again.',
      );

      outcome = await admin().inviteStaff(
        fullName: 'Asha',
        email: 'a@example.com',
        phone: '',
        roleId: 'r-area-manager',
        role: StaffRole.manager,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminFailed).fieldErrors[StaffField.role],
        'You cannot give someone that role.',
      );
      expect(staff.inserts, isEmpty);
    });

    test('a custom role is written as role_id with its base role', () async {
      boot(_actor(StaffRole.manager));
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: 'r-senior-fd',
        role: StaffRole.frontDesk,
        branchIds: const <String>[_branchA],
      );
      expect(outcome, isA<StaffAdminSucceeded>());
      expect(staff.assignmentWrites.single, <String, Object?>{
        'id': 'x',
        'roleId': 'r-senior-fd',
        'role': StaffRole.frontDesk,
        'branchIds': <String>[_branchA],
      });
    });

    test('a role deleted meanwhile is refused before the write', () async {
      boot(_actor(StaffRole.owner));
      staff.roles.remove('r-senior-fd');
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
        roleId: 'r-senior-fd',
        role: StaffRole.frontDesk,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminFailed).fieldErrors[StaffField.role],
        'That role no longer exists. Reload the page and pick again.',
      );
      expect(staff.assignmentWrites, isEmpty);
    });

    test('the staff.edit guard sentence is shown as written', () async {
      // a_staff_guard_edit raises 42501 with a sentence for a person; RLS's
      // own 42501 keeps the generic refusal.
      final AppFailure guard = await _staffWriteFailure(
        const PostgrestException(
          message: 'You do not have permission to add staff.',
          code: '42501',
        ),
      );
      expect(guard.isRefusal, isTrue);
      expect(guard.message, 'You do not have permission to add staff.');

      final AppFailure rls = await _staffWriteFailure(
        const PostgrestException(
          message:
              'new row violates row-level security policy for table "staff"',
          code: '42501',
        ),
      );
      expect(rls.message, mapError(rls.cause!).message);

      final AppFailure self = await _staffWriteFailure(
        const PostgrestException(
          message: 'You cannot change your own role.',
          code: '23514',
        ),
      );
      expect(self.message, 'You cannot change your own role.');
    });
  });

  test('assignableRoles is the console table', () {
    expect(assignableRoles(StaffRole.owner), <StaffRole>[
      StaffRole.owner,
      StaffRole.manager,
      StaffRole.frontDesk,
      StaffRole.trainer,
    ]);
    expect(assignableRoles(StaffRole.manager), <StaffRole>[
      StaffRole.frontDesk,
      StaffRole.trainer,
    ]);
    expect(assignableRoles(StaffRole.frontDesk), isEmpty);
    expect(assignableRoles(StaffRole.trainer), isEmpty);
  });
}

Future<AppFailure> _staffWriteFailure(Object error) async {
  try {
    await guardStaffWrite<void>(() async => throw error);
  } on AppFailure catch (failure) {
    return failure;
  }
  throw StateError('guardStaffWrite did not throw');
}

class _ThrowingStaffRepository extends _FakeStaffRepository {
  _ThrowingStaffRepository(this.error);

  final Object error;

  @override
  Future<int> updateStaffAssignment(
    String id, {
    required String roleId,
    required StaffRole role,
    required List<String> branchIds,
  }) async => throw mapError(error);
}
