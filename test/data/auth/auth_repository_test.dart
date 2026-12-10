// No network, no real Supabase: exercises the pure error-mapping logic that
// [AuthRepository.linkStaffAccount] relies on, against the fixed SQLSTATE
// codes `link_staff_account()` raises. See
// `../logfitness_saas/supabase/migrations/20260927120000_staff_account_can_be_linked_by_a_manager.sql`.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/auth/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapLinkFailure', () {
    test('no_data_found (P0002) maps to noInvitation', () {
      final failure = mapLinkFailure(
        const PostgrestException(
          message: 'No pending invitation for this email address',
          code: 'P0002',
        ),
      );

      expect(failure, LinkFailure.noInvitation);
    });

    test('too_many_rows (P0003) maps to ambiguousInvitation', () {
      final failure = mapLinkFailure(
        const PostgrestException(
          message: 'query returned more than one row',
          code: 'P0003',
        ),
      );

      expect(failure, LinkFailure.ambiguousInvitation);
    });

    test('insufficient_privilege (42501) maps to notAuthenticated', () {
      final failure = mapLinkFailure(
        const PostgrestException(message: 'Not authenticated', code: '42501'),
      );

      expect(failure, LinkFailure.notAuthenticated);
    });

    test('any other code maps to unknown', () {
      final failure = mapLinkFailure(
        const PostgrestException(message: 'boom', code: '57014'),
      );

      expect(failure, LinkFailure.unknown);
    });

    test('a missing code maps to unknown', () {
      final failure = mapLinkFailure(
        const PostgrestException(message: 'boom'),
      );

      expect(failure, LinkFailure.unknown);
    });
  });

  group('LinkException', () {
    test('carries the mapped failure and includes it in toString', () {
      const exception = LinkException(
        LinkFailure.noInvitation,
        'No pending invitation for this email address',
      );

      expect(exception.failure, LinkFailure.noInvitation);
      expect(exception.toString(), contains('noInvitation'));
    });
  });
}
