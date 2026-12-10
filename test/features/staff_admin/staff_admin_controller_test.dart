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
    required List<String> branchIds,
    required String invitedBy,
  }) async {
    inserts.add(<String, Object?>{
      'orgId': orgId,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'role': role,
      'branchIds': branchIds,
      'invitedBy': invitedBy,
    });
    if (insertError != null) throw mapError(insertError!);
    return 'new-staff';
  }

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
    required StaffRole role,
    required List<String> branchIds,
  }) async {
    assignmentWrites.add(<String, Object?>{
      'id': id,
      'role': role,
      'branchIds': branchIds,
    });
    return rowsChanged;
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
        'Asha Rai was invited. They can sign up with asha@example.com to get in.',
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
        'Asha Rai was invited. They can sign up with asha@example.com to get in.',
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
        role: StaffRole.trainer,
        branchIds: const <String>[_branchA, _branchB],
      );
      expect((outcome as StaffAdminFailed).fieldErrors, <String, String>{
        StaffField.fullName: 'Name is required',
        StaffField.email: 'Enter a valid email address',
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

  group('updateStaffAssignment', () {
    test('a manager cannot promote to manager', () async {
      boot(_actor(StaffRole.manager));
      final StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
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
        role: StaffRole.trainer,
        branchIds: const <String>[_branchA],
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'You cannot reassign another manager.',
      );
      expect(staff.assignmentWrites, isEmpty);
    });

    test('saved, and zero rows is a refusal', () async {
      boot(_actor(StaffRole.owner));
      StaffAdminOutcome outcome = await admin().updateStaffAssignment(
        'x',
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

class _ThrowingStaffRepository extends _FakeStaffRepository {
  _ThrowingStaffRepository(this.error);

  final Object error;

  @override
  Future<int> updateStaffAssignment(
    String id, {
    required StaffRole role,
    required List<String> branchIds,
  }) async => throw mapError(error);
}
