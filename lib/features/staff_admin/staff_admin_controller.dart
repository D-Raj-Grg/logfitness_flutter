// The staff administration actions: invite, status, role and branches.
//
// A port of `logfitness_saas/app/(app)/staff/actions.ts` -- same checks in
// the same order, same sentences. Every check here is a statement of the
// rule, not the enforcement of it: RLS and the `guard_staff_assignment` /
// `validate_staff_branches` triggers refuse independently, and when they do
// the refusal reaches the screen through [StaffAdminFailed], never a silent
// no-op (see `staff_capabilities.dart`).
//
// Declared with a manual `Notifier`/`Provider` rather than `@riverpod`, the
// same choice `member_admin_controller.dart` makes.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/notifications/notification_template.dart';
import 'package:logfitness_flutter/data/members/member_card.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_attendance.dart';
import 'package:logfitness_flutter/data/staff/staff_attendance_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_card.dart';
import 'package:logfitness_flutter/data/staff/staff_cards_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';

/// The result of one staff administration write.
sealed class StaffAdminOutcome {
  const StaffAdminOutcome();
}

class StaffAdminSucceeded extends StaffAdminOutcome {
  const StaffAdminSucceeded(this.message, {this.sticky = false});

  /// The console's success sentence.
  final String message;

  /// The sentence carries something to pass on or act on (the console's
  /// `sticky`), so it should stay on screen rather than flash past.
  final bool sticky;
}

class StaffAdminFailed extends StaffAdminOutcome {
  const StaffAdminFailed(this.failure, {this.fieldErrors = const {}});

  /// A failure for a form with sentences next to fields. [failure]'s message
  /// is the first of them, for a caller that has nowhere to put a field
  /// error.
  StaffAdminFailed.fields(Map<String, String> errors)
    : this(
        AppFailure(FailureKind.invalid, errors.values.first),
        fieldErrors: errors,
      );

  final AppFailure failure;

  /// Keyed by [StaffField]. Empty when the failure belongs to the whole form.
  final Map<String, String> fieldErrors;
}

/// Everyone on the team, for the staff list.
final staffListProvider = FutureProvider.autoDispose<List<StaffMember>>((ref) {
  return ref.watch(staffRepositoryProvider).listStaff();
});

/// The gym's roles (`staff_roles`), for the pickers and for naming each
/// person's role.
final staffRolesProvider = FutureProvider.autoDispose<List<StaffRoleOption>>((
  ref,
) {
  return ref.watch(staffRepositoryProvider).listStaffRoles();
});

/// One colleague, for their record. `null` when there is no such row.
final staffMemberProvider = FutureProvider.autoDispose
    .family<StaffMember?, String>((ref, String id) {
      return ref.watch(staffRepositoryProvider).getStaff(id);
    });

/// Every card [staffId] has held, newest first, for the door card tile.
final staffCardsProvider = FutureProvider.autoDispose
    .family<List<StaffCard>, String>((ref, String staffId) {
      return ref.watch(staffCardsRepositoryProvider).listStaffCards(staffId);
    });

/// One window of a staff member's clock-ins. [page] is 1-based.
typedef StaffAttendanceQuery = ({
  String staffId,
  DateTime on,
  DateTime to,
  List<String>? branchIds,
  int page,
});

/// The totals over a window: the "Last clock-in" tile and the sentence above
/// the Attendance tab. `branchIds` and `page` do not apply to it.
final staffAttendanceSummaryProvider = FutureProvider.autoDispose
    .family<
      StaffAttendanceSummary?,
      ({String staffId, DateTime on, DateTime to})
    >((ref, ({String staffId, DateTime on, DateTime to}) query) {
      return ref
          .watch(staffAttendanceRepositoryProvider)
          .getStaffAttendanceSummary(
            query.staffId,
            from: query.on,
            to: query.to,
          );
    });

/// One page of shifts, 25 to a page as on the console.
final staffShiftsProvider = FutureProvider.autoDispose
    .family<StaffShiftPage, StaffAttendanceQuery>((
      ref,
      StaffAttendanceQuery query,
    ) {
      return ref
          .watch(staffAttendanceRepositoryProvider)
          .listStaffAttendance(
            query.staffId,
            on: query.on,
            to: query.to,
            branchIds: query.branchIds,
            page: query.page,
          );
    });

class StaffAdmin extends Notifier<bool> {
  @override
  bool build() => false; // true while a write is in flight

  /// `inviteStaff`: the row, then the invitation email.
  ///
  /// The email is best effort exactly as upstream: an invitation that was
  /// created is never rolled back because a message could not be sent, and
  /// the success sentence says which of the two happened -- read back from
  /// the queued row, because a gym with no email gateway gets a `skipped`
  /// row and "an email is on its way" would then be untrue.
  Future<StaffAdminOutcome> inviteStaff({
    required String fullName,
    required String email,
    required String phone,
    required String? roleId,
    required StaffRole role,
    required List<String> branchIds,
    bool activate = false,
    String password = '',
    String confirm = '',
  }) {
    // "Activate now" sets their password on the spot (the console's
    // `mode: 'activate'`), so the password is checked before anything is
    // written.
    final Map<String, String> passwordErrors = activate
        ? validateStaffPassword(password: password, confirm: confirm)
        : const <String, String>{};
    return _run(null, (CurrentStaff actor) async {
      final StaffFormResult<InviteStaffInput> parsed = validateInviteStaff(
        fullName: fullName,
        email: email,
        phone: phone,
        roleId: roleId,
        role: role,
        branchIds: branchIds,
      );
      if (!parsed.isValid || passwordErrors.isNotEmpty) {
        return StaffAdminFailed.fields(<String, String>{
          ...parsed.fieldErrors,
          ...passwordErrors,
        });
      }
      final InviteStaffInput input = parsed.value!;

      // RLS stops a manager creating an owner but permits another manager;
      // the product rule is narrower, so it is stated here as upstream.
      if (!assignableRoles(actor.role).contains(input.role)) {
        return StaffAdminFailed.fields(const <String, String>{
          StaffField.role: 'You cannot give someone that role.',
        });
      }

      final StaffAdminFailed? stale = await _checkPickedRole(
        actor,
        input.roleId,
        input.role,
      );
      if (stale != null) return stale;

      final String invitedId;
      try {
        invitedId = await ref
            .read(staffRepositoryProvider)
            .inviteStaff(
              orgId: actor.orgId,
              fullName: input.fullName,
              email: input.email,
              phone: input.phone,
              roleId: input.roleId,
              role: input.role,
              branchIds: input.branchIds,
              invitedBy: actor.staffId,
            );
      } on AppFailure catch (failure) {
        if (failure.code == '23505') {
          bool trashed = false;
          try {
            trashed = await ref
                .read(staffRepositoryProvider)
                .emailIsInTrash(input.email);
          } on Object {
            // Only a better sentence was at stake.
          }
          if (trashed) {
            return StaffAdminFailed(
              AppFailure(
                FailureKind.duplicate,
                'That email belongs to someone in the trash. Restore them '
                'from the trash instead.',
                cause: failure,
                code: failure.code,
              ),
            );
          }
          return StaffAdminFailed(
            AppFailure(
              FailureKind.duplicate,
              'Someone with that email address is already on your team.',
              cause: failure,
              code: failure.code,
            ),
          );
        }
        rethrow;
      }

      if (activate) {
        ref.invalidate(staffListProvider);
        try {
          final StaffPasswordReset result = await ref
              .read(staffRepositoryProvider)
              .resetStaffPassword(invitedId, password);
          ref.invalidate(staffListProvider);
          if (result.outcome ==
              StaffPasswordResetOutcome.linkedResetEmailSent) {
            return StaffAdminSucceeded(
              '${result.message} The password you typed was not applied.',
              sticky: true,
            );
          }
          return StaffAdminSucceeded(
            '${input.fullName} is active. They can sign in with '
            '${input.email} and that password now.',
          );
        } on AppFailure catch (failure) {
          // The row exists either way; "failed" alone would invite a second
          // try that then hits "already on your team".
          return StaffAdminSucceeded(
            '${input.fullName} was added as Invited, but could not be '
            'activated: ${failure.message} Use Activate on their record to '
            'try again.',
            sticky: true,
          );
        }
      }

      final bool emailed = await _sendInvite(actor, input, invitedId);
      ref.invalidate(staffListProvider);

      return StaffAdminSucceeded(
        emailed
            ? '${input.fullName} was invited and an email is on its way to '
                  '${input.email}.'
            : '${input.fullName} was added as Invited. No email went out '
                  '(this gym has no email set up), so tell them to sign up '
                  'with ${input.email}, or use Activate on their record to '
                  'set a password.',
        sticky: !emailed,
      );
    });
  }

  /// Queues the `staff_invite` email and says whether it is really queued.
  /// Never throws: the person is on the team either way.
  Future<bool> _sendInvite(
    CurrentStaff actor,
    InviteStaffInput input,
    String invitedId,
  ) async {
    try {
      final NotificationsRepository notifications = ref.read(
        notificationsRepositoryProvider,
      );
      final NotificationTemplatePreview? template = await notifications
          .previewNotificationTemplate(
            actor.orgId,
            NotificationEvent.staffInvite,
            NotificationChannel.email,
            'en',
          );

      final Map<String, String> vars = <String, String>{
        'member_name': input.fullName,
        'name': input.fullName,
        'gym_name': actor.orgName,
        'email': input.email,
      };
      String fill(String? text) => (text ?? '').replaceAllMapped(
        RegExp(r'\{\{([a-z_]+)\}\}'),
        (Match match) => vars[match.group(1)] ?? '',
      );

      final String subject = fill(template?.subject);
      final String messageId = await notifications.enqueueNotification(
        channel: NotificationChannel.email,
        event: NotificationEvent.staffInvite,
        to: input.email,
        subject: subject.isEmpty
            ? 'You have been invited to ${actor.orgName}'
            : subject,
        body: fill(template?.body),
        staffId: invitedId,
        dedupeKey: 'staff_invite:$invitedId',
      );

      final NotificationStatus? status = await notifications.notificationStatus(
        messageId,
      );
      return status == NotificationStatus.queued;
    } on Object {
      return false;
    }
  }

  /// `setStaffStatus`. Reactivating someone who never signed up puts them
  /// back to "awaiting signup", not "active": an active row with no account
  /// behind it looks fine and then cannot be linked or given a password.
  Future<StaffAdminOutcome> setStaffStatus(String staffId, StaffStatus status) {
    return _run(staffId, (CurrentStaff actor) async {
      if (staffId == actor.staffId) {
        return const StaffAdminFailed(
          AppFailure(FailureKind.invalid, 'You cannot change your own status.'),
        );
      }

      final StaffRepository repository = ref.read(staffRepositoryProvider);
      final StaffStatusTarget? target = await repository.readStatusTarget(
        staffId,
      );
      if (target == null) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.notFound,
            'That staff member could not be found.',
          ),
        );
      }
      if (target.role == StaffRole.owner && actor.role != StaffRole.owner) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            'Only an owner can change another owner.',
          ),
        );
      }

      final StaffStatus next = status == StaffStatus.active && !target.linked
          ? StaffStatus.invited
          : status;
      final int changed = await repository.setStaffStatus(staffId, next);
      if (changed == 0) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            'That staff member could not be updated.',
          ),
        );
      }
      return const StaffAdminSucceeded('Updated.');
    });
  }

  /// `trashStaff`: out of the team list and unable to sign in, with their
  /// payments, check-ins and sessions kept. `a_staff_trash` forces them
  /// inactive and repeats these checks.
  Future<StaffAdminOutcome> trashStaff(String staffId) {
    return _run(staffId, (CurrentStaff actor) async {
      if (staffId == actor.staffId) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.invalid,
            'You cannot move yourself to the trash.',
          ),
        );
      }
      final StaffRepository repository = ref.read(staffRepositoryProvider);
      final StaffTrashTarget? target = await repository.readTrashTarget(
        staffId,
      );
      final StaffAdminFailed? refused = _trashReach(actor, target);
      if (refused != null) return refused;
      if (target!.trashed) return const StaffAdminSucceeded('Moved to trash.');

      final int changed = await repository.setTrashed(staffId, trashed: true);
      if (changed == 0) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            'They could not be moved to the trash.',
          ),
        );
      }
      return StaffAdminSucceeded('${target.fullName} moved to the trash.');
    });
  }

  /// `restoreStaff`: back from the trash as Deactivated; Reactivate is a
  /// separate, deliberate step.
  Future<StaffAdminOutcome> restoreStaff(String staffId) {
    return _run(staffId, (CurrentStaff actor) async {
      final StaffRepository repository = ref.read(staffRepositoryProvider);
      final StaffTrashTarget? target = await repository.readTrashTarget(
        staffId,
      );
      final StaffAdminFailed? refused = _trashReach(actor, target);
      if (refused != null) return refused;
      if (!target!.trashed) return const StaffAdminSucceeded('Restored.');

      final int changed = await repository.setTrashed(staffId, trashed: false);
      if (changed == 0) {
        return const StaffAdminFailed(
          AppFailure(FailureKind.refused, 'They could not be restored.'),
        );
      }
      return StaffAdminSucceeded('${target.fullName} restored.');
    });
  }

  /// `deleteStaffForever`: owners only, and only from the trash. Anyone with
  /// history stays in the trash; the foreign keys refuse with `23503`.
  Future<StaffAdminOutcome> deleteStaffForever(String staffId) {
    return _run(staffId, (CurrentStaff actor) async {
      if (actor.role != StaffRole.owner) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            'Only an owner can delete someone for good.',
          ),
        );
      }
      if (staffId == actor.staffId) {
        return const StaffAdminFailed(
          AppFailure(FailureKind.invalid, 'You cannot delete yourself.'),
        );
      }
      final StaffRepository repository = ref.read(staffRepositoryProvider);
      final StaffTrashTarget? target = await repository.readTrashTarget(
        staffId,
      );
      if (target == null) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.notFound,
            'That staff member could not be found.',
          ),
        );
      }
      if (!target.trashed) {
        return const StaffAdminFailed(
          AppFailure(FailureKind.invalid, 'Move them to the trash first.'),
        );
      }
      final int deleted;
      try {
        deleted = await repository.deleteForever(staffId);
      } on AppFailure catch (failure) {
        if (failure.code == '23503') {
          return StaffAdminFailed(
            AppFailure(
              FailureKind.refused,
              '${target.fullName} has history here (payments, check-ins or '
              'sessions), so they stay in the trash. They cannot sign in and '
              'do not show in any list.',
              cause: failure,
              code: failure.code,
            ),
          );
        }
        rethrow;
      }
      if (deleted == 0) {
        return const StaffAdminFailed(
          AppFailure(FailureKind.refused, 'They could not be deleted.'),
        );
      }
      return StaffAdminSucceeded('${target.fullName} deleted.');
    });
  }

  /// The reach trash and restore share: within the role ceiling and, below
  /// an owner, inside the actor's own branches. `null` when it is fine.
  StaffAdminFailed? _trashReach(CurrentStaff actor, StaffTrashTarget? target) {
    if (target == null) {
      return const StaffAdminFailed(
        AppFailure(
          FailureKind.notFound,
          'That staff member could not be found.',
        ),
      );
    }
    if (!assignableRoles(actor.role).contains(target.role)) {
      return const StaffAdminFailed(
        AppFailure(
          FailureKind.refused,
          'You cannot do that to someone at or above your own level.',
        ),
      );
    }
    if (actor.role != StaffRole.owner &&
        target.branchIds.any((String id) => !actor.branchIds.contains(id))) {
      return const StaffAdminFailed(
        AppFailure(
          FailureKind.refused,
          'They work at a branch you do not run.',
        ),
      );
    }
    return null;
  }

  /// `updateStaffAssignment`: role and branches.
  ///
  /// [roleId] is the gym role picked and [role] its base role, as the
  /// console's form sends both; the role is read back before the write and a
  /// mismatch is refused.
  Future<StaffAdminOutcome> updateStaffAssignment(
    String staffId, {
    required String? roleId,
    required StaffRole role,
    required List<String> branchIds,
  }) {
    return _run(staffId, (CurrentStaff actor) async {
      // `updateStaffAssignmentSchema`.
      if (roleId == null || roleId.isEmpty) {
        return StaffAdminFailed.fields(const <String, String>{
          StaffField.role: 'Pick a role',
        });
      }
      final String? branchError = staffBranchCountError(role, branchIds);
      if (branchError != null) {
        return StaffAdminFailed.fields(<String, String>{
          StaffField.branchIds: branchError,
        });
      }

      // The same ceiling inviteStaff applies.
      if (!assignableRoles(actor.role).contains(role)) {
        return StaffAdminFailed.fields(const <String, String>{
          StaffField.role: 'You cannot give someone that role.',
        });
      }

      if (staffId == actor.staffId) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.invalid,
            'You cannot change your own role or branches here.',
          ),
        );
      }

      // A manager may only assign branches they cover themselves.
      if (actor.role != StaffRole.owner &&
          branchIds.any((String id) => !actor.branchIds.contains(id))) {
        return StaffAdminFailed.fields(const <String, String>{
          StaffField.branchIds: 'You can only assign branches you work at.',
        });
      }

      // Read first: none of the checks above look at the target's current
      // role, and an RLS-filtered update is zero rows, not an error.
      final StaffRepository repository = ref.read(staffRepositoryProvider);
      final StaffRole? current = await repository.readRole(staffId);
      if (current == null) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.notFound,
            'That staff member could not be found.',
          ),
        );
      }
      if (current == StaffRole.owner && actor.role != StaffRole.owner) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            'Only an owner can change another owner.',
          ),
        );
      }
      if (current == StaffRole.manager && actor.role != StaffRole.owner) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            'You cannot reassign another manager.',
          ),
        );
      }

      final StaffAdminFailed? stale = await _checkPickedRole(
        actor,
        roleId,
        role,
      );
      if (stale != null) return stale;

      final int changed = await repository.updateStaffAssignment(
        staffId,
        roleId: roleId,
        role: role,
        branchIds: branchIds,
      );
      if (changed == 0) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            'That staff member could not be updated.',
          ),
        );
      }
      // The console's branching (`actions.ts`): the base role lives in their
      // session claims, so a change there waits for a fresh sign-in. A
      // different role on the same base only changes the permission set,
      // which get_my_permissions() reads on every request.
      if (role == current) {
        return const StaffAdminSucceeded(
          'Saved. Their new permissions apply on their next page load.',
        );
      }
      return const StaffAdminSucceeded(
        'Saved. It takes effect the next time they sign in.',
      );
    });
  }

  /// `assignStaffCard`. [cardUid] is normalised and checked the way the
  /// console's `cardUidSchema` does, so a mistyped number is a sentence here;
  /// `assign_staff_card` checks again, and decides who may card whom.
  Future<StaffAdminOutcome> assignStaffCard({
    required String staffId,
    required String cardUid,
    bool replace = false,
  }) {
    final String uid = normalizeCardUid(cardUid);
    if (!isValidCardUid(uid)) {
      return Future<StaffAdminOutcome>.value(
        const StaffAdminFailed(
          AppFailure(
            FailureKind.invalid,
            'A card UID is 8 to 20 hex characters',
          ),
        ),
      );
    }
    return _run(staffId, (CurrentStaff actor) async {
      await ref
          .read(staffCardsRepositoryProvider)
          .assignStaffCard(staffId: staffId, cardUid: uid, replace: replace);
      ref
        ..invalidate(staffCardsProvider(staffId))
        // The RPC clears the matching unassigned scans.
        ..invalidate(unassignedCardScansProvider);
      // A staff card can be a printed one, which the Stock tab shows as held.
      refreshCardLists(ref);
      return const StaffAdminSucceeded(
        'Card assigned. Tapping it at the door now clocks them in or out.',
      );
    });
  }

  /// `revokeStaffCard`: lost, stolen, handed back. The reason stays on the
  /// card's history row.
  Future<StaffAdminOutcome> revokeStaffCard({
    required String staffId,
    required String reason,
  }) {
    final String trimmed = reason.trim();
    final String? error = trimmed.isEmpty
        ? 'Say why the card is being revoked'
        : trimmed.length > 500
        ? 'Keep the reason to 500 characters'
        : null;
    if (error != null) {
      return Future<StaffAdminOutcome>.value(
        StaffAdminFailed(AppFailure(FailureKind.invalid, error)),
      );
    }
    return _run(staffId, (CurrentStaff actor) async {
      await ref
          .read(staffCardsRepositoryProvider)
          .revokeStaffCard(staffId: staffId, reason: trimmed);
      ref.invalidate(staffCardsProvider(staffId));
      refreshCardLists(ref);
      return const StaffAdminSucceeded(
        'Card revoked. The reader refuses it from now on.',
      );
    });
  }

  /// `resetStaffPassword`, through the `staff-password-reset` Edge Function
  /// (the console uses the service role, which no client holds).
  ///
  /// [targetRole] is the record's role, for the console's ceiling: a manager
  /// may reset front desk and trainers only. The function checks it again,
  /// with branch scope, against the caller's token.
  ///
  /// [password] is passed straight through and never kept: not in state, not
  /// in the outcome, not in a log.
  Future<StaffAdminOutcome> resetStaffPassword({
    required String staffId,
    required StaffRole targetRole,
    required String password,
    required String confirm,
  }) {
    final Map<String, String> errors = validateStaffPassword(
      password: password,
      confirm: confirm,
    );
    if (errors.isNotEmpty) {
      return Future<StaffAdminOutcome>.value(StaffAdminFailed.fields(errors));
    }
    return _run(staffId, (CurrentStaff actor) async {
      if (staffId == actor.staffId) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.invalid,
            'Change your own password from the sign-in page instead.',
          ),
        );
      }
      if (!assignableRoles(actor.role).contains(targetRole)) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.refused,
            "You cannot reset that person's password.",
          ),
        );
      }
      final StaffPasswordReset result = await ref
          .read(staffRepositoryProvider)
          .resetStaffPassword(staffId, password);
      return StaffAdminSucceeded(
        result.outcome == StaffPasswordResetOutcome.linkedResetEmailSent
            ? '${result.message} The password you typed was not applied.'
            : result.message,
      );
    });
  }

  /// The console's `resolvePickedRole`: the picked role, read back. Refuses
  /// one that is gone, whose base role is not the one the form sent (a stale
  /// screen), or that is above the actor's ceiling -- so a manager cannot hand
  /// out a custom role built on manager or owner. `null` when it is fine.
  Future<StaffAdminFailed?> _checkPickedRole(
    CurrentStaff actor,
    String roleId,
    StaffRole claimedBase,
  ) async {
    final StaffRoleOption? picked = await ref
        .read(staffRepositoryProvider)
        .getStaffRole(roleId);
    final String? error = picked == null
        ? 'That role no longer exists. Reload the page and pick again.'
        : picked.baseRole != claimedBase
        ? 'That role has changed. Reload the page and pick again.'
        : !assignableRoles(actor.role).contains(picked.baseRole)
        ? 'You cannot give someone that role.'
        : null;
    if (error == null) return null;
    ref.invalidate(staffRolesProvider);
    return StaffAdminFailed.fields(<String, String>{StaffField.role: error});
  }

  /// Runs [action] as the signed-in staff member. Anything thrown becomes a
  /// [StaffAdminFailed] carrying the mapped failure -- the database's own
  /// sentence when it wrote one -- and nothing is swallowed.
  Future<StaffAdminOutcome> _run(
    String? staffId,
    Future<StaffAdminOutcome> Function(CurrentStaff actor) action,
  ) async {
    if (state) {
      return const StaffAdminFailed(
        AppFailure(FailureKind.invalid, 'That change is already saving.'),
      );
    }

    state = true;
    try {
      final CurrentStaff? actor = await ref.read(staffDisplayProvider.future);
      if (actor == null) {
        return const StaffAdminFailed(
          AppFailure(
            FailureKind.unauthenticated,
            'Your session has expired. Sign in again to continue.',
          ),
        );
      }
      final StaffAdminOutcome outcome = await action(actor);
      if (outcome is StaffAdminSucceeded && staffId != null) {
        ref
          ..invalidate(staffListProvider)
          ..invalidate(staffMemberProvider(staffId));
      }
      return outcome;
    } catch (error, stackTrace) {
      return StaffAdminFailed(mapError(error, stackTrace));
    } finally {
      state = false;
    }
  }
}

final staffAdminProvider = NotifierProvider<StaffAdmin, bool>(StaffAdmin.new);
