// Exercises AuthController against a fake AuthRepository -- no network, no
// real Supabase client. sessionProvider/claimsProvider are overridden with
// fixed values so ref.invalidate(...) inside the controller never reaches
// the real (uninitialized) Supabase.instance.client.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/auth/auth_repository.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/auth/auth_error_text.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthRepository implements AuthRepository {
  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<UserResponse> updatePassword(String password) async =>
      UserResponse.fromJson(const <String, dynamic>{});
  Object? signInError;
  Object? linkError;
  String linkedPrincipalId = 'staff-1';
  int refreshSessionCallCount = 0;
  int signOutCallCount = 0;

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    if (signInError != null) {
      throw signInError!;
    }
    return AuthResponse();
  }

  @override
  Future<void> signOut() async {
    signOutCallCount++;
  }

  /// What [refreshSession] hands back; `null` means "no session refreshed".
  Session? refreshedSession;

  @override
  Future<Session?> refreshSession() async {
    refreshSessionCallCount++;
    return refreshedSession;
  }

  @override
  Future<String> linkStaffAccount() async {
    if (linkError != null) {
      throw linkError!;
    }
    return linkedPrincipalId;
  }

  CurrentStaff? staffRow;

  @override
  Future<CurrentStaff?> currentStaff() async => staffRow;
}

/// A session whose access token carries [payload] as its claims, so
/// `AppClaims.fromSession` decodes exactly what the test says.
Session _sessionWithClaims(Map<String, dynamic> payload) {
  String segment(Map<String, dynamic> map) =>
      base64Url.encode(utf8.encode(jsonEncode(map))).replaceAll('=', '');
  return Session(
    accessToken:
        '${segment({'alg': 'HS256', 'typ': 'JWT'})}.${segment(payload)}.sig',
    tokenType: 'bearer',
    user: const User(
      id: 'user-1',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
    ),
  );
}

const _staffPayload = <String, dynamic>{
  'org_id': 'org-1',
  'branch_ids': ['branch-1'],
  'staff_role': 'front_desk',
  'staff_id': 'staff-1',
};

const _memberPayload = <String, dynamic>{
  'org_id': 'org-1',
  'branch_ids': ['branch-1'],
  'member_id': 'member-1',
};

const _activeStaffRow = CurrentStaff(
  staffId: 'staff-1',
  orgId: 'org-1',
  orgName: 'Lord of Gyms',
  fullName: 'Sita Staff',
  email: 'sita@example.com',
  role: StaffRole.frontDesk,
  branchIds: ['branch-1'],
);

Session _fakeSession() => Session(
  accessToken: 'fake-access-token',
  tokenType: 'bearer',
  user: const User(
    id: 'user-1',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-01-01T00:00:00Z',
  ),
);

const _memberClaims = AppClaims(
  orgId: 'org-1',
  memberId: 'member-1',
  branchIds: ['branch-1'],
);

const _staffClaims = AppClaims(
  orgId: 'org-1',
  staffId: 'staff-1',
  staffRole: StaffRole.frontDesk,
  branchIds: ['branch-1'],
);

/// A container whose session is signed in and carries [claims], for
/// exercising the real `principal()` resolution.
ProviderContainer _signedIn(FakeAuthRepository repository, AppClaims? claims) {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(repository),
      sessionProvider.overrideWithValue(_fakeSession()),
      claimsProvider.overrideWithValue(claims),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  late FakeAuthRepository fakeRepository;
  late ProviderContainer container;

  setUp(() {
    fakeRepository = FakeAuthRepository();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(fakeRepository),
        sessionProvider.overrideWithValue(null),
        claimsProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
  });

  test('sign-in failure surfaces an error', () async {
    fakeRepository.signInError = Exception('invalid credentials');

    await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'a@b.com', password: 'wrong');

    final state = container.read(authControllerProvider);
    expect(state.hasError, isTrue);
  });

  test('sign-in success settles with no error', () async {
    await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'a@b.com', password: 'correct');

    final state = container.read(authControllerProvider);
    expect(state.hasError, isFalse);
    expect(state.value, isNull);
  });

  test(
    'no staff row for this email signs the account out as non-staff',
    () async {
      fakeRepository.linkError = const LinkException(LinkFailure.noInvitation);

      await container.read(authControllerProvider.notifier).linkPrincipal();

      final state = container.read(authControllerProvider);
      expect(state.hasError, isFalse);
      expect(
        state.value,
        const LinkOutcome.notLinked(LinkFailure.noInvitation),
      );
      expect(fakeRepository.refreshSessionCallCount, 0);
      expect(fakeRepository.signOutCallCount, 1);
      expect(container.read(signInNoticeProvider), kStaffOnlyMessage);
    },
  );

  test(
    'an ambiguous invitation keeps the session for the owner to fix',
    () async {
      fakeRepository.linkError = const LinkException(
        LinkFailure.ambiguousInvitation,
      );

      await container.read(authControllerProvider.notifier).linkPrincipal();

      expect(fakeRepository.signOutCallCount, 0);
      expect(container.read(signInNoticeProvider), isNull);
    },
  );

  test('signing in again clears the staff-only notice', () async {
    container.read(signInNoticeProvider.notifier).show(kStaffOnlyMessage);

    await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'a@b.com', password: 'correct');

    expect(container.read(signInNoticeProvider), isNull);
  });

  group('principal', () {
    test('member claims are signed out with the staff-only notice', () async {
      final signedIn = _signedIn(fakeRepository, _memberClaims);

      final principal = await signedIn.read(principalProvider.future);

      expect(principal, const Principal.signedOut());
      expect(fakeRepository.signOutCallCount, 1);
      expect(
        signedIn.read(signInNoticeProvider),
        'Gym Tross is for gym staff. Members, use the LOG Fitness app.',
      );
    });

    test('staff claims resolve to staff without signing out', () async {
      final signedIn = _signedIn(fakeRepository, _staffClaims);

      final principal = await signedIn.read(principalProvider.future);

      expect(principal, const Principal.staff(_staffClaims));
      expect(fakeRepository.signOutCallCount, 0);
      expect(signedIn.read(signInNoticeProvider), isNull);
    });

    test('no claims and no staff row is notLinked, not signed out', () async {
      final signedIn = _signedIn(fakeRepository, null);

      final principal = await signedIn.read(principalProvider.future);

      expect(principal, const Principal.notLinked());
      expect(fakeRepository.signOutCallCount, 0);
    });

    test('a staff row whose refresh yields staff claims is staff', () async {
      fakeRepository
        ..staffRow = _activeStaffRow
        ..refreshedSession = _sessionWithClaims(_staffPayload);
      final signedIn = _signedIn(fakeRepository, null);

      final principal = await signedIn.read(principalProvider.future);

      expect(principal, isA<PrincipalStaff>());
      expect(
        (principal as PrincipalStaff).claims.staffRole,
        StaffRole.frontDesk,
      );
      expect(fakeRepository.signOutCallCount, 0);
    });

    test(
      'a staff row whose refresh yields member claims is turned away',
      () async {
        fakeRepository
          ..staffRow = _activeStaffRow
          ..refreshedSession = _sessionWithClaims(_memberPayload);
        final signedIn = _signedIn(fakeRepository, null);

        final principal = await signedIn.read(principalProvider.future);

        expect(principal, const Principal.signedOut());
        expect(fakeRepository.signOutCallCount, 1);
        expect(signedIn.read(signInNoticeProvider), kStaffOnlyMessage);
      },
    );

    test('a staff row behind a claimless token is pending refresh', () async {
      const staff = CurrentStaff(
        staffId: 'staff-1',
        orgId: 'org-1',
        orgName: 'Lord of Gyms',
        fullName: 'Sita Staff',
        email: 'sita@example.com',
        role: StaffRole.frontDesk,
        branchIds: ['branch-1'],
      );
      fakeRepository.staffRow = staff;
      final signedIn = _signedIn(fakeRepository, null);

      final principal = await signedIn.read(principalProvider.future);

      expect(principal, const Principal.staffPendingRefresh(staff));
      expect(fakeRepository.refreshSessionCallCount, 1);
    });
  });

  test('an ambiguous invitation maps to its own case', () async {
    fakeRepository.linkError = const LinkException(
      LinkFailure.ambiguousInvitation,
    );

    await container.read(authControllerProvider.notifier).linkPrincipal();

    final state = container.read(authControllerProvider);
    expect(state.hasError, isFalse);
    expect(
      state.value,
      const LinkOutcome.notLinked(LinkFailure.ambiguousInvitation),
    );
  });

  test('a successful link refreshes the session exactly once', () async {
    fakeRepository
      ..linkedPrincipalId = 'staff-42'
      ..refreshedSession = _sessionWithClaims(_staffPayload);

    await container.read(authControllerProvider.notifier).linkPrincipal();

    final state = container.read(authControllerProvider);
    expect(state.hasError, isFalse);
    expect(state.value, const LinkOutcome.linked('staff-42'));
    expect(fakeRepository.refreshSessionCallCount, 1);
    expect(fakeRepository.signOutCallCount, 0);
  });

  test('a deactivated colleague (linked, but no staff claims and no active row) '
      'is signed out instead of spinning on /link', () async {
    // link_staff_account() returns the existing id whatever the row's
    // status; the hook and current_staff() only see active staff.
    fakeRepository
      ..refreshedSession = _sessionWithClaims(const {})
      ..staffRow = null;

    await container.read(authControllerProvider.notifier).linkPrincipal();

    final state = container.read(authControllerProvider);
    expect(state.hasError, isFalse);
    expect(state.value, const LinkOutcome.notLinked(LinkFailure.noInvitation));
    expect(fakeRepository.signOutCallCount, 1);
    expect(
      container.read(signInNoticeProvider),
      'This staff login is not active. Ask your gym owner to turn it back on.',
    );
    expect(container.read(signInNoticeProvider), isNot(kStaffOnlyMessage));
  });

  test(
    'a link whose token is still claimless but has an active row stays linked',
    () async {
      // The hook lagging (or disabled) is not a reason to sign out: the
      // principal resolves to staffPendingRefresh and says so.
      fakeRepository
        ..refreshedSession = null
        ..staffRow = _activeStaffRow;

      await container.read(authControllerProvider.notifier).linkPrincipal();

      expect(
        container.read(authControllerProvider).value,
        const LinkOutcome.linked('staff-1'),
      );
      expect(fakeRepository.signOutCallCount, 0);
    },
  );

  test(
    'an unexpected link failure surfaces as an error, not notLinked',
    () async {
      fakeRepository.linkError = Exception('network down');

      await container.read(authControllerProvider.notifier).linkPrincipal();

      final state = container.read(authControllerProvider);
      expect(state.hasError, isTrue);
    },
  );

  // Named for what it actually proves. Whether the session, claims and
  // principal are really cleared is verified in test/app/router_test.dart
  // ('sign-out returns to /login and leaves no stale principal behind'),
  // which drives mutable holders rather than the constant overrides used
  // here -- an invalidate against a constant override cannot be observed.
  test('sign-out reaches the repository and settles without error', () async {
    await container.read(authControllerProvider.notifier).signOut();

    expect(fakeRepository.signOutCallCount, 1);
    final state = container.read(authControllerProvider);
    expect(state.hasError, isFalse);
  });
}
