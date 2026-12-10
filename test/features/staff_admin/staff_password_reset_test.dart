// Staff password reset through the `staff-password-reset` Edge Function: the
// contract's responses, the "not deployed yet" failure, and that the
// password never comes back out.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/staff/staff_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String _password = 'correct horse 42';

CurrentStaff _actor(StaffRole role) => CurrentStaff(
  staffId: 'me',
  orgId: 'org-1',
  orgName: 'Iron Temple',
  fullName: 'Me',
  email: 'me@example.com',
  role: role,
  branchIds: role == StaffRole.owner ? const <String>[] : const <String>['a'],
);

class _FakeStaffRepository implements StaffRepository {
  final List<String> calls = <String>[];
  Object? error;
  StaffPasswordReset result = const StaffPasswordReset(
    StaffPasswordResetOutcome.passwordChanged,
    'Password changed. They can sign in with it straight away.',
  );

  @override
  Future<StaffPasswordReset> resetStaffPassword(
    String staffId,
    String password,
  ) async {
    calls.add(staffId);
    if (error != null) throw mapStaffPasswordResetError(error!);
    return result;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  group('mapStaffPasswordResetError', () {
    test('the function not being deployed is a clear failure', () {
      // The gateway's own 404 has no `error` key.
      final AppFailure failure = mapStaffPasswordResetError(
        const FunctionException(
          status: 404,
          details: <String, dynamic>{
            'code': 'NOT_FOUND',
            'message': 'Requested function was not found',
          },
        ),
      );
      expect(failure.message, kPasswordResetUnavailable);
      expect(
        kPasswordResetUnavailable,
        'Password resets are not available yet. Use the web console.',
      );
    });

    test('no connection is the same clear failure', () {
      expect(
        mapStaffPasswordResetError(const SocketException('down')).message,
        kPasswordResetUnavailable,
      );
      expect(
        mapStaffPasswordResetError(
          const FunctionsFetchException(details: 'down'),
        ).message,
        kPasswordResetUnavailable,
      );
    });

    test("the function's own sentence is shown as written", () {
      final AppFailure notFound = mapStaffPasswordResetError(
        const FunctionException(
          status: 404,
          details: <String, dynamic>{
            'error': 'That staff member could not be found.',
          },
        ),
      );
      expect(notFound.message, 'That staff member could not be found.');
      expect(notFound.kind, FailureKind.notFound);

      final AppFailure refused = mapStaffPasswordResetError(
        const FunctionException(
          status: 403,
          details: <String, dynamic>{
            'error': "You cannot reset that person's password.",
          },
        ),
      );
      expect(refused.isRefusal, isTrue);
      expect(refused.message, "You cannot reset that person's password.");

      final AppFailure field = mapStaffPasswordResetError(
        const FunctionException(
          status: 400,
          details: <String, dynamic>{
            'error': 'Password must be at least 8 characters',
            'field_errors': <String, dynamic>{
              'password': <String>['Password must be at least 8 characters'],
            },
          },
        ),
      );
      expect(field.message, 'Password must be at least 8 characters');
    });

    test('a gateway 401 without `error` asks to sign in again', () {
      final AppFailure failure = mapStaffPasswordResetError(
        const FunctionException(
          status: 401,
          details: <String, dynamic>{'code': 401, 'message': 'Invalid JWT'},
        ),
      );
      expect(failure.kind, FailureKind.unauthenticated);
    });
  });

  test('parseStaffPasswordReset reads the outcome and the sentence', () {
    final StaffPasswordReset created = parseStaffPasswordReset(
      <String, dynamic>{
        'ok': true,
        'outcome': 'account_created',
        'message':
            'Account created. Asha can sign in with a@x.com and this password.',
      },
    );
    expect(created.outcome, StaffPasswordResetOutcome.accountCreated);
    expect(
      created.message,
      'Account created. Asha can sign in with a@x.com and this password.',
    );
    expect(
      parseStaffPasswordReset(<String, dynamic>{
        'outcome': 'something_new',
      }).outcome,
      StaffPasswordResetOutcome.unknown,
    );
  });

  group('resetStaffPassword', () {
    late _FakeStaffRepository staff;
    late ProviderContainer container;

    void boot(StaffRole role) {
      container = ProviderContainer(
        overrides: [
          staffRepositoryProvider.overrideWithValue(staff),
          staffDisplayProvider.overrideWith((ref) async => _actor(role)),
        ],
      );
      container.listen<bool>(staffAdminProvider, (_, _) {});
    }

    setUp(() => staff = _FakeStaffRepository());
    tearDown(() => container.dispose());

    StaffAdmin admin() => container.read(staffAdminProvider.notifier);

    test(
      'the password rules are the console schema, before any call',
      () async {
        boot(StaffRole.owner);
        StaffAdminOutcome outcome = await admin().resetStaffPassword(
          staffId: 'x',
          targetRole: StaffRole.trainer,
          password: 'short',
          confirm: 'short',
        );
        expect((outcome as StaffAdminFailed).fieldErrors, <String, String>{
          StaffField.password: 'Password must be at least 8 characters',
        });

        outcome = await admin().resetStaffPassword(
          staffId: 'x',
          targetRole: StaffRole.trainer,
          password: _password,
          confirm: '$_password!',
        );
        expect((outcome as StaffAdminFailed).fieldErrors, <String, String>{
          StaffField.confirm: 'Passwords do not match',
        });
        expect(staff.calls, isEmpty);
      },
    );

    test('your own password is refused with the console sentence', () async {
      boot(StaffRole.owner);
      final StaffAdminOutcome outcome = await admin().resetStaffPassword(
        staffId: 'me',
        targetRole: StaffRole.owner,
        password: _password,
        confirm: _password,
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        'Change your own password from the sign-in page instead.',
      );
      expect(staff.calls, isEmpty);
    });

    test('a manager cannot reset a manager', () async {
      boot(StaffRole.manager);
      final StaffAdminOutcome outcome = await admin().resetStaffPassword(
        staffId: 'x',
        targetRole: StaffRole.manager,
        password: _password,
        confirm: _password,
      );
      expect(
        (outcome as StaffAdminFailed).failure.message,
        "You cannot reset that person's password.",
      );
      expect(staff.calls, isEmpty);
    });

    test("success is the server's sentence and never the password", () async {
      boot(StaffRole.manager);
      final StaffAdminOutcome outcome = await admin().resetStaffPassword(
        staffId: 'x',
        targetRole: StaffRole.trainer,
        password: _password,
        confirm: _password,
      );
      final String message = (outcome as StaffAdminSucceeded).message;
      expect(
        message,
        'Password changed. They can sign in with it straight away.',
      );
      expect(message, isNot(contains(_password)));
    });

    test(
      'an adopted account says the typed password was not applied',
      () async {
        boot(StaffRole.owner);
        staff.result = const StaffPasswordReset(
          StaffPasswordResetOutcome.linkedResetEmailSent,
          'Asha already had an account with a@x.com, so it was linked and a '
          'password reset email was sent to them instead.',
        );
        final StaffAdminOutcome outcome = await admin().resetStaffPassword(
          staffId: 'x',
          targetRole: StaffRole.trainer,
          password: _password,
          confirm: _password,
        );
        expect(
          (outcome as StaffAdminSucceeded).message,
          endsWith('The password you typed was not applied.'),
        );
      },
    );

    test('not deployed yet reaches the screen, without the password', () async {
      boot(StaffRole.owner);
      staff.error = const FunctionException(
        status: 404,
        details: <String, dynamic>{
          'message': 'Requested function was not found',
        },
      );
      final StaffAdminOutcome outcome = await admin().resetStaffPassword(
        staffId: 'x',
        targetRole: StaffRole.trainer,
        password: _password,
        confirm: _password,
      );
      final AppFailure failure = (outcome as StaffAdminFailed).failure;
      expect(failure.message, kPasswordResetUnavailable);
      expect(failure.toString(), isNot(contains(_password)));
    });
  });
}
