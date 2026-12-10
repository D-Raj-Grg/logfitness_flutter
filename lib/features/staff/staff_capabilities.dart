// ============================================================================
// THIS FILE IS UX ONLY. IT IS NOT ACCESS CONTROL.
//
// CLAUDE.md: "Role gates the shell, RLS gates the data. Client-side role
// checks are UX only. Never treat a hidden button as an access control."
//
// Everything below decides what a staff member is *offered*. What they can
// actually read or write is decided in Postgres, by RLS policies and by the
// guard triggers behind the RPCs, against the claims on their JWT. The two
// are deliberately independent: this table can be wrong, or stale, or
// bypassed by a modified client, and the database still refuses.
//
// The corollary matters as much as the rule: because the database refuses
// independently, **its refusal must always reach the screen**. Hiding a
// button and then swallowing the `42501` that comes back anyway is how the
// web console shipped its 2026-09-07 bug, where a manager acting outside
// their branches saw a refusal rendered as success. `FailureView` in
// `lib/features/common/failure_view.dart` exists so that cannot recur here;
// never pair a gate in this file with a silent catch.
// ============================================================================
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';

/// A single thing a staff member may be offered in the app.
///
/// One entry per clause of PLANNING.md §4. Screens and nav destinations ask
/// for a capability rather than testing a role, so §4 is stated exactly once
/// and a role change is a change to [_capabilitiesByRole] alone.
enum StaffCapability {
  // --- front desk (PLANNING.md §4, `front_desk` row) -----------------------
  /// Scan and manual check-in.
  checkIn,

  /// `record_payment`.
  collectPayment,

  /// Walk-in signup: the visitor log and the `register_member` behind it.
  walkInSignup,

  /// `renew_membership`.
  renewMembership,

  /// Today's collection sheet via `daily_collection`.
  viewTodaysCollection,

  /// Find a member and read their record.
  ///
  /// §4 lists "member management" against `manager`, not `front_desk`, but
  /// the same row grants front desk renewals and payment collection — both of
  /// which begin by finding the member. So *lookup* is separated from
  /// *management*: the destructive half stays manager-and-up, which is what
  /// §4's "freezes, cancellations, refunds" actually enumerates. The web
  /// console draws the line in the same place — `nav-items.ts` gives Members
  /// to `owner`, `manager` and `front_desk`.
  lookUpMember,

  /// `set_member_left` / `reactivate_member`.
  ///
  /// Front desk and up, decided 2026-09-11, aligning this app with both the
  /// database and the console after the three disagreed.
  ///
  /// The database settles it: `jwt_can_serve_members()` is
  /// `{owner, manager, front_desk}` and `set_member_left` is `security
  /// invoker`, so a front desk is already permitted to run it. A gate here
  /// that refused them protected nothing — RLS is the boundary — and only hid
  /// the action from the one person who ever learns the fact. The console
  /// agrees: `requireRole('owner', 'manager', 'front_desk')`.
  ///
  /// And an unrecorded departure is not neutral. It leaves someone counted as
  /// an active member, which inflates exactly the numbers the chain reports
  /// exist to get right — churn especially. Making the desk fetch a manager to
  /// write down "they moved to Pokhara" is how it stops being written down.
  ///
  /// Reversible (`reactivate_member`) and non-financial, which is what
  /// separates it from [cancelMembership].
  recordDeparture,

  /// The Cards destination: the printed-card stock and who holds a card --
  /// `link_card_stock_uid`, `assign_card_stock_to_member`,
  /// `set_card_stock_status`.
  ///
  /// Front desk and up, transcribed from the database: all three RPCs gate on
  /// `jwt_can_serve_members()` (`{owner, manager, front_desk}`) and raise
  /// `42501` for a trainer, and the console's `/cards` is
  /// `requireRole('owner', 'manager', 'front_desk')`. The desk is who is
  /// standing there when a member asks for a card, or hands one back.
  manageCards,

  // --- trainer (PLANNING.md §4, `trainer` row) ----------------------------
  /// Own classes and sessions, and attendance for them. Trainer-only by §4;
  /// managers and owners administer the timetable on the web console.
  manageOwnClasses,

  // --- manager (PLANNING.md §4, `manager` row) ----------------------------
  /// Editing a member record, archiving, restoring.
  manageMembers,

  /// `freeze_membership` / `unfreeze_membership`.
  freezeMembership,

  /// `cancel_membership` only. Cancelling voids an entitlement someone paid
  /// for, which is why it sits with refunds rather than with [recordDeparture].
  cancelMembership,

  /// `refund_payment` / `reverse_payment`.
  refundPayment,

  /// Branch reports: `daily_collection` over a range, `arrears_report`.
  viewBranchReports,

  /// Add, edit, activate and deactivate membership plans (Settings -> Plans).
  ///
  /// Owner and manager, matching the console's `requireRole('owner',
  /// 'manager')` on `/plans`. A front desk may add a plan inline while
  /// registering a member on the console; that path is not a Settings screen
  /// and is not offered here. A manager is bounded to plans sold inside their
  /// own branches (`canScopePlan`), which RLS enforces independently.
  managePlans,

  /// The gym's closed days: weekly days off and one-off holidays (Settings ->
  /// Gym schedule).
  ///
  /// Owner and manager, matching the console's `requireRole('owner',
  /// 'manager')` on `/settings/schedule`. The database says the same:
  /// `add_org_holiday` and `remove_org_holiday` admit those two roles, and
  /// `set_org_setting` admits a manager for the one key `weekly_off` while
  /// every other key stays owner-only.
  manageGymSchedule,

  /// Send one member or one walk-in a message by hand.
  ///
  /// Front desk and up, and not a guess: `member_message_target` gates on
  /// `{owner, manager, front_desk}` itself and **refuses a trainer**, so this
  /// set is transcribed from the function rather than from §4. The desk is who
  /// chases dues, and a member standing at the counter owing money is exactly
  /// the person the nightly sweep already missed.
  sendMemberMessage,

  /// Broadcast one message to every member and walk-in at once.
  ///
  /// Front desk and up, and transcribed from the database rather than from §4:
  /// `jwt_can_announce()` admits `{owner, manager, front_desk}` and all four
  /// announcement RPCs -- `announcement_audience_count`, `send_announcement`,
  /// `send_announcement_test`, `cancel_announcement` -- guard on it.
  /// **A trainer is refused `42501` and is absent here.**
  ///
  /// Widened from `{owner, manager}` on 2026-09-18 (migration
  /// `20260918100000_announcement_front_desk.sql`; the console's
  /// `nav-items.ts` and `announcements/actions.ts` were relaxed to match). The
  /// desk is who is standing there when the gym has to say it is shut, and the
  /// reach did not widen with the role: `announcement_branch_scope` bounds a
  /// non-owner to their own `branch_ids`, and a desk with no branch of its own
  /// is refused outright rather than handed the chain.
  sendAnnouncement,

  /// The delivery log -- was this member told, and what did the gateway say.
  ///
  /// Owner and manager, matching the console's
  /// `requireRole('owner', 'manager')` on `/notifications`. The desk sells the
  /// renewal; it does not audit whether the chain's SMS credits are running
  /// out. RLS agrees independently: a non-manager's rows are bounded to their
  /// own branches.
  viewNotificationLog,

  /// Numbering a fresh run of printed cards (`create_card_stock_range`) and
  /// the card designer. Not built here -- it ends in a print-shop PDF, which
  /// stays on the desktop -- so this only decides who is told where to go: the
  /// Cards screen points an owner or manager at the web console.
  ///
  /// Owner and manager, as the RPC is: "Only owners and managers can number
  /// cards". A purchasing decision, so it is not the desk's.
  numberCards,

  /// Staff administration: the staff list and a colleague's record, inviting
  /// someone, deactivating and reactivating them, and changing their role and
  /// branches (Account -> Staff).
  ///
  /// Owner and manager, matching the console's `requireRole('owner',
  /// 'manager')` on `/staff` and every staff action. Moved into this app by an
  /// owner decision on 2026-12-10; creating branches stays console-only.
  ///
  /// A manager's reach is narrower than the destination suggests, and RLS
  /// draws it, not this file. Copied from the live policies on `staff`:
  ///
  /// ```sql
  /// -- "owners and managers invite staff" (INSERT)
  /// with check (is_org_member(org_id) and (jwt_is_owner() or (
  ///   jwt_staff_role() = 'manager'::staff_role
  ///   and role = any (array['front_desk'::staff_role, 'trainer'::staff_role])
  ///   and branch_ids <@ jwt_branch_ids())))
  ///
  /// -- "staff update permitted rows" (UPDATE)
  /// using (is_org_member(org_id) and (jwt_is_owner()
  ///   or (jwt_staff_role() = 'manager'::staff_role and role <> 'owner'::staff_role)
  ///   or id = jwt_staff_id()))
  /// with check (is_org_member(org_id) and (jwt_is_owner()
  ///   or (jwt_staff_role() = 'manager'::staff_role and role <> 'owner'::staff_role
  ///       and branch_ids <@ jwt_branch_ids())
  ///   or id = jwt_staff_id()))
  /// ```
  ///
  /// So a manager administers front desk and trainers inside their own
  /// branches; `guard_staff_assignment` additionally refuses a manager
  /// touching another manager's row or promoting anyone past front desk /
  /// trainer.
  manageStaff,

  /// Staff door cards (`assign_staff_card` / `revoke_staff_card`) and a
  /// colleague's clock-in history, on the staff record.
  ///
  /// Owner and manager: both RPCs raise "Only owners and managers can ...
  /// staff cards" for anyone else. Who may card *whom* is narrower, and the
  /// RPCs plus RLS decide it, not this file. Copied from the live policies on
  /// `staff_cards`:
  ///
  /// ```sql
  /// -- "owners and managers assign staff cards" (INSERT)
  /// with check (is_org_member(org_id) and assigned_by = jwt_staff_id()
  ///   and revoked_at is null and revoked_by is null and revoke_reason is null
  ///   and jwt_staff_role() = any (array['owner'::staff_role, 'manager'::staff_role])
  ///   and exists (select 1 from staff t
  ///     where t.id = staff_cards.staff_id and t.org_id = staff_cards.org_id
  ///       and (jwt_is_owner() or (
  ///         t.role = any (array['front_desk'::staff_role, 'trainer'::staff_role])
  ///         and t.branch_ids && jwt_branch_ids())))))
  ///
  /// -- "owners and managers revoke staff cards" (UPDATE): the same
  /// -- exists (...) in USING, and with check revoked_by = jwt_staff_id().
  /// ```
  ///
  /// So an owner cards anyone, themselves included; a manager only front
  /// desk and trainers who share a branch with them.
  manageStaffCards,

  /// The gym SIM as a phone: SMS conversations, replying, and the call log.
  ///
  /// Owner and manager, transcribed from the database rather than from §4:
  /// `phone_staff_org()` -- the first line of `phone_conversations`,
  /// `phone_thread`, `phone_mark_read`, `phone_mark_calls_seen`,
  /// `phone_unread_counts` and `phone_send` -- raises `42501` unless the caller
  /// is the owner or a manager, and the RLS on `sim_calls` and `sms_opt_outs`
  /// says the same. **A front desk is refused**, and so is a trainer. The
  /// console's `/phone` is `requireRole('owner', 'manager')`.
  usePhone,

  // --- owner (PLANNING.md §4, `owner` row) --------------------------------
  /// The gateway, the reminder schedule and the gym's own wording.
  ///
  /// Owner only, and every policy on `notification_providers`,
  /// `notification_rules` and `notification_templates` says the same thing
  /// without consulting this file. Two things follow from that and both matter:
  /// a manager reaching the RPC anyway is refused `42501`, and a manager
  /// *reading* `notification_providers` gets an empty list rather than a
  /// refusal -- so anything derived from "has this org got a gateway" has to be
  /// gated on this capability, or a manager is told a gym with three gateways
  /// has none.
  configureNotifications,

  /// The gym's letterhead: registered name, address, PAN/VAT, terms and logo,
  /// printed on every invoice and receipt.
  ///
  /// Owner only. `orgs` UPDATE and the `org-logos` storage writes both require
  /// `jwt_is_owner()` in RLS, and the console's `/settings` is
  /// `requireRole('owner')`. A manager reaching the screen anyway would be
  /// refused `42501` on save.
  manageOrgProfile,

  /// Add a number to, or remove one from, the SMS opt-out list.
  ///
  /// Owner only: `phone_set_opt_out` raises `42501` ("Only the owner can change
  /// who gets offers") for anyone else, as every SIM modem setting does. A
  /// manager still *reads* the list (`usePhone`).
  managePhoneOptOuts,

  /// The fees catalogue: registration, card and any other charge on top of a
  /// plan, and which plans carry it (Settings -> Fees).
  ///
  /// Owner only. `fees` INSERT and UPDATE require `jwt_is_owner()` in RLS, and
  /// the console's `/settings/fees` is `requireRole('owner')`: pricing the gym
  /// is the owner's call. Every seller can *read* the catalogue -- the counter
  /// quotes from it -- which is why this is a gate on the screen, not on the
  /// data. A manager reaching the screen anyway would be refused on save.
  manageFees,

  /// Manager capability across *every* branch in the org, rather than only
  /// the branches on the staff row. Read by the branch switcher, never by a
  /// nav destination — an owner's surface is a manager's surface widened, not
  /// a different set of screens.
  accessAllBranches,

  // --- member app invites (2.0 parity, Task 4.4) ---------------------------
  /// Invite one member to the member app (`app_invite_preview`,
  /// `invite_member_to_app`): makes a new PIN and texts or emails it.
  ///
  /// Front desk and up, transcribed from `member_pin_authorize`, which gates
  /// both RPCs on `jwt_can_serve_members()` -- `{owner, manager, front_desk}` --
  /// and, outside the owner, on the member's home branch. The console's
  /// `DESK_ROLES`. A trainer is refused `42501`.
  inviteToApp,

  /// Invite many members at once (`app_invite_bulk_count`,
  /// `invite_members_to_app_bulk`).
  ///
  /// Owner and manager only: both RPCs raise `insufficient_privilege` for
  /// anyone else, and the console's `BULK_ROLES` is the same pair. A manager's
  /// reach is their own branches (`has_branch_access`), an owner's the org.
  bulkInviteToApp,

  // --- 2.0 parity programme (appended; ordering above is unchanged) -------
  /// Close a member's renewal request (Mark done / Reject) and see the
  /// Requests destination.
  ///
  /// Front desk and up, as `handle_renewal_request` says
  /// (`jwt_can_serve_members()`) and as the console's
  /// `requireRole('owner', 'manager', 'front_desk')` on `/members/requests`
  /// says. A branch-scoped caller is still refused outside their branches by
  /// the RPC itself.
  handleMemberRequests,

  /// Set, generate, text or remove a member's LOG Fitness app PIN, and read
  /// whether they have one.
  ///
  /// Front desk and up: `member_pin_authorize` admits
  /// `jwt_can_serve_members()` and bounds a non-owner to the member's home
  /// branch, and the console's PIN actions are requireRole of the same three.
  /// A trainer never sees a PIN control.
  managePins,
}

/// "Check-in (scan and manual), collect payment, walk-in signup, renewals,
/// today's collection."
const Set<StaffCapability> _frontDesk = <StaffCapability>{
  StaffCapability.checkIn,
  StaffCapability.collectPayment,
  StaffCapability.walkInSignup,
  StaffCapability.renewMembership,
  StaffCapability.viewTodaysCollection,
  StaffCapability.lookUpMember,
  StaffCapability.recordDeparture,
  StaffCapability.sendMemberMessage,
  StaffCapability.sendAnnouncement,
  StaffCapability.manageCards,
  StaffCapability.inviteToApp,

  StaffCapability.handleMemberRequests,
  StaffCapability.managePins,
};

/// "Everything front desk can do, plus member management, freezes,
/// cancellations, refunds, and branch reports."
const Set<StaffCapability> _manager = <StaffCapability>{
  ..._frontDesk,
  StaffCapability.manageMembers,
  StaffCapability.freezeMembership,
  StaffCapability.cancelMembership,
  StaffCapability.refundPayment,
  StaffCapability.viewBranchReports,
  StaffCapability.viewNotificationLog,
  StaffCapability.managePlans,
  StaffCapability.numberCards,
  StaffCapability.manageGymSchedule,
  StaffCapability.bulkInviteToApp,
  StaffCapability.manageStaff,
  StaffCapability.manageStaffCards,

  StaffCapability.usePhone,
};

/// PLANNING.md §4, transcribed. This is the whole role model; nothing else in
/// the app may switch on a [StaffRole].
const Map<StaffRole, Set<StaffCapability>>
_capabilitiesByRole = <StaffRole, Set<StaffCapability>>{
  StaffRole.frontDesk: _frontDesk,

  // "Own classes and sessions, attendance for them." Deliberately disjoint
  // from the front desk set: a trainer is not a cashier.
  StaffRole.trainer: <StaffCapability>{StaffCapability.manageOwnClasses},

  StaffRole.manager: _manager,

  // "Manager capability across every branch in the org." The only difference
  // from a manager is reach, so the set is the manager set plus that reach.
  StaffRole.owner: <StaffCapability>{
    ..._manager,
    StaffCapability.accessAllBranches,
    StaffCapability.configureNotifications,
    StaffCapability.manageOrgProfile,
    StaffCapability.managePhoneOptOuts,
    StaffCapability.manageFees,
  },
};

/// What [role] is offered, per PLANNING.md §4.
Set<StaffCapability> capabilitiesFor(StaffRole role) =>
    _capabilitiesByRole[role] ?? const <StaffCapability>{};

/// The signed-in staff member's role, or `null` when the session is not a
/// staff principal (or has not resolved yet).
///
/// Reads [principalProvider] rather than the claims directly so the
/// `*PendingRefresh` state — linked, but carrying a token minted before the
/// claims existed — resolves to a role too, instead of rendering an empty
/// shell while the refresh lands.
final staffRoleProvider = Provider<StaffRole?>((ref) {
  final principal = ref.watch(principalProvider).value;
  return switch (principal) {
    PrincipalStaff(:final claims) => claims.staffRole,
    PrincipalStaffPendingRefresh(:final staff) => staff.role,
    _ => null,
  };
});

/// What the signed-in staff member is offered. Empty for a non-staff or
/// unresolved session, so a widget that gates on a capability fails closed.
final staffCapabilitiesProvider = Provider<Set<StaffCapability>>((ref) {
  final role = ref.watch(staffRoleProvider);
  return role == null ? const <StaffCapability>{} : capabilitiesFor(role);
});
