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

import 'package:logfitness_flutter/data/staff/permission_key.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_permissions.dart';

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
  /// *management*. The web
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

  /// `archive_member` / `restore_member` -- `members.edit`.
  ///
  /// Front desk and up where the gym role carries the key (owner decision
  /// 2026-12-10), as on the console. Both RPCs are `security invoker`, so RLS
  /// admits `jwt_can_serve_members()` at the member's home branch.
  manageMembers,

  // --- manager (PLANNING.md §4, `manager` row) ----------------------------

  /// `freeze_membership` / `unfreeze_membership` -- `memberships.freeze`.
  ///
  /// This and the next two are front desk and up *where the gym role carries
  /// the key* (owner decision 2026-12-10), as on the console: the permission
  /// catalogue allows them to `front_desk`, and the RPCs check the key and
  /// then RLS, which admits `jwt_can_serve_members()` at the person's own
  /// branches.
  freezeMembership,

  /// `cancel_membership` -- `memberships.cancel`. Voids an entitlement someone
  /// paid for, so it is its own key rather than part of [recordDeparture].
  cancelMembership,

  /// `refund_payment` -- `payments.refund`.
  refundPayment,

  /// The Reports destination and its exports -- `reports.view`, as every
  /// console page under `/reports`. Arrears and the collection link inside it
  /// also need `payments.view` ([viewTodaysCollection]).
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

  /// The door readers (Settings -> Devices): register, rename, rotate the key,
  /// disable and enable.
  ///
  /// Owner and manager with `settings.devices`, as the console's page is;
  /// `register_device`, `rotate_device_key` and `update_device` refuse anyone
  /// else and bound a manager to their own branches.
  manageDevices,

  // --- owner (PLANNING.md §4, `owner` row) --------------------------------
  /// Turn a reader into a SIM modem or back, and rotate a SIM modem's key.
  ///
  /// Owner only: a modem reads every SMS the gym sends, and both
  /// `set_device_sms_modem` and `rotate_device_key` on a modem refuse a
  /// manager.
  manageSimModem,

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

  // --- per-gym permissions (2.0 parity, Task 3.5) ---------------------------
  // Each of these splits an action out of a broader capability above because
  // the console gates it on a different permission key. Every one is granted
  // to exactly the roles that already had the action, so the split narrows
  // nothing and widens nothing on its own; [_permissionsByCapability] is what
  // can then take it away.

  /// Add a member, edit their details, and close a renewal request (Mark
  /// done / Reject) -- `members.edit` in the console (`createMember`,
  /// `updateMember`, `handleRenewalRequest`). Front desk and up, as the
  /// register and edit screens always were.
  editMembers,

  /// Give or take back a member's door card -- `cards.view` in the console
  /// (`assignMemberCard`). Front desk and up, the same people as [checkIn],
  /// which gated it before.
  issueMemberCards,

  /// Adjust a sold membership's dates or price -- `memberships.adjust`.
  /// Manager and up, the same people as [manageMembers], which gated it
  /// before.
  adjustMembership,

  /// Mark a payment as never received (`reverse_payment`) --
  /// `payments.reverse`. Manager and up, the same people as [refundPayment],
  /// which gated it before.
  reversePayment,

  /// Mark a walk-in arrived and message them -- `visitors.manage` (the
  /// console's `canWorkCallbacks`). Front desk and up, the same people as
  /// [sendMemberMessage], which gated it before.
  workVisitorCallbacks,

  /// Delete a visitor. Owner only here, and additionally `visitors.manage`, as
  /// the console's `deleteVisitor` requires. The console and the delete policy
  /// ("owners and managers delete visitors") also admit a manager at their own
  /// branches; this app does not offer that yet.
  deleteVisitor,

  /// Invite staff, edit a colleague's role, branches and status, reset their
  /// password, and give or take back their door card -- `staff.edit`. Owner
  /// and manager, the same people as [manageStaff].
  editStaff,

  /// Reply to and start SMS conversations from the gym phone --
  /// `phone.reply`. Owner and manager, the same people as [usePhone].
  replyFromPhone,

  /// The gym's branches, read-only (Settings -> Branches). Owner and manager.
  /// No permission key: the console has no manager-facing branch list to
  /// mirror (its `/branches` is `branches.manage`, the editor, which stays on
  /// the console), and every staff role can read the rows anyway.
  viewBranchList,

  /// Check-in's History tab: the attendance log for a day or a run of days --
  /// `checkin.view` (the console's `/check-in/history`). Front desk and up,
  /// the same people as [checkIn], which gated it before.
  viewCheckIns,

  /// Users & Roles: create, edit and delete the gym's roles and their
  /// permissions -- `roles.manage`, for roles below your own: an owner edits
  /// every role but Owner, a manager front desk and trainer level roles
  /// (`can_manage_role()`). Owner and manager since 2026-12-17.
  manageRoles,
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
  StaffCapability.sendMemberMessage,
  StaffCapability.sendAnnouncement,
  StaffCapability.manageCards,
  StaffCapability.inviteToApp,

  StaffCapability.handleMemberRequests,
  StaffCapability.managePins,

  StaffCapability.editMembers,
  StaffCapability.issueMemberCards,
  StaffCapability.workVisitorCallbacks,
  StaffCapability.viewCheckIns,

  ..._needsKnownPermissions,
};

/// What a front desk is offered only once its gym role's keys have been read
/// and carry them. Unlike the rest of the map there is no safe guess while
/// they are unknown: a gym may well have unticked these for the desk, and the
/// button would be one the server refuses.
const Set<StaffCapability> _needsKnownPermissions = <StaffCapability>{
  StaffCapability.recordDeparture,
  StaffCapability.manageMembers,
  StaffCapability.freezeMembership,
  StaffCapability.cancelMembership,
  StaffCapability.refundPayment,
};

/// Everything front desk can do, plus branch reports, settings and staff.
const Set<StaffCapability> _manager = <StaffCapability>{
  ..._frontDesk,
  StaffCapability.viewBranchReports,
  StaffCapability.viewNotificationLog,
  StaffCapability.managePlans,
  StaffCapability.numberCards,
  StaffCapability.manageGymSchedule,
  StaffCapability.bulkInviteToApp,
  StaffCapability.manageStaff,
  StaffCapability.manageStaffCards,

  StaffCapability.usePhone,

  StaffCapability.adjustMembership,
  StaffCapability.reversePayment,
  StaffCapability.editStaff,
  StaffCapability.replyFromPhone,
  StaffCapability.viewBranchList,
  StaffCapability.manageDevices,

  // Roles below their own: front desk and trainer level (since 2026-12-17).
  StaffCapability.manageRoles,
};

/// PLANNING.md §4, transcribed. This is the whole role model; nothing else in
/// the app may switch on a [StaffRole].
const Map<StaffRole, Set<StaffCapability>>
_capabilitiesByRole = <StaffRole, Set<StaffCapability>>{
  StaffRole.frontDesk: _frontDesk,

  // A trainer is not a cashier. Classes are not built in this app, so what is
  // left is what the console and the database already give the built-in
  // Trainer role: the visitor log (`visitors.view`; every staff role may
  // insert and update `visitors` at their branches) and the attendance log
  // (`checkin.view`; every staff role may read `attendance`).
  StaffRole.trainer: <StaffCapability>{
    StaffCapability.walkInSignup,
    StaffCapability.viewCheckIns,
  },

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
    StaffCapability.deleteVisitor,
    StaffCapability.manageSimModem,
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

/// The permission keys each capability needs, ALL of them, transcribed from
/// the console's `requirePermission(...)` / `perms.includes(...)` on the
/// matching page or action (saas `feat/staff-permissions`). A capability
/// missing from this map needs no key.
///
/// A key can only take a capability away: [capabilitiesWithPermissions]
/// starts from the role map and removes, never adds.
const Map<StaffCapability, Set<PermissionKey>>
_permissionsByCapability = <StaffCapability, Set<PermissionKey>>{
  // Check-in page is `checkin.view`; scanning and manual check-in are
  // `checkin.use`. This app's check-in screen is only the console, so it
  // needs both.
  StaffCapability.checkIn: <PermissionKey>{
    PermissionKey.checkinView,
    PermissionKey.checkinUse,
  },
  StaffCapability.collectPayment: <PermissionKey>{
    PermissionKey.paymentsCollect,
  },
  StaffCapability.viewCheckIns: <PermissionKey>{PermissionKey.checkinView},
  // The Cards page and every card action (`/cards`, `cards.view`).
  StaffCapability.manageCards: <PermissionKey>{PermissionKey.cardsView},
  // `create_card_stock_range` / the designer (only a pointer here).
  StaffCapability.numberCards: <PermissionKey>{
    PermissionKey.cardsView,
    PermissionKey.cardsNumbering,
  },
  // The Visitors page and logging a walk-in (`createVisitor`).
  StaffCapability.walkInSignup: <PermissionKey>{PermissionKey.visitorsView},
  StaffCapability.renewMembership: <PermissionKey>{
    PermissionKey.paymentsCollect,
  },
  // The console's Payments page (`dailyCollection`).
  StaffCapability.viewTodaysCollection: <PermissionKey>{
    PermissionKey.paymentsView,
  },
  StaffCapability.lookUpMember: <PermissionKey>{PermissionKey.membersView},
  // `markMemberLeft` / `reactivateMember`.
  StaffCapability.recordDeparture: <PermissionKey>{PermissionKey.membersEdit},
  // Archive / restore (`archiveMember`, `restoreMember`).
  StaffCapability.manageMembers: <PermissionKey>{PermissionKey.membersEdit},
  StaffCapability.freezeMembership: <PermissionKey>{
    PermissionKey.membershipsFreeze,
  },
  StaffCapability.cancelMembership: <PermissionKey>{
    PermissionKey.membershipsCancel,
  },
  StaffCapability.refundPayment: <PermissionKey>{PermissionKey.paymentsRefund},
  StaffCapability.viewBranchReports: <PermissionKey>{PermissionKey.reportsView},
  StaffCapability.managePlans: <PermissionKey>{PermissionKey.plansManage},
  StaffCapability.manageGymSchedule: <PermissionKey>{
    PermissionKey.settingsSchedule,
  },
  StaffCapability.sendMemberMessage: <PermissionKey>{
    PermissionKey.membersMessage,
  },
  StaffCapability.sendAnnouncement: <PermissionKey>{
    PermissionKey.announcementsSend,
  },
  StaffCapability.viewNotificationLog: <PermissionKey>{
    PermissionKey.notificationsView,
  },
  // The staff list and a colleague's record, attendance included.
  StaffCapability.manageStaff: <PermissionKey>{PermissionKey.staffView},
  // `assignStaffCard` / `revokeStaffCard`.
  StaffCapability.manageStaffCards: <PermissionKey>{
    PermissionKey.staffView,
    PermissionKey.staffEdit,
  },
  StaffCapability.usePhone: <PermissionKey>{PermissionKey.phoneView},
  StaffCapability.configureNotifications: <PermissionKey>{
    PermissionKey.settingsNotifications,
  },
  StaffCapability.manageOrgProfile: <PermissionKey>{
    PermissionKey.settingsGeneral,
  },
  // Opt-outs are part of "Manage the gym phone" (`phone_set_opt_out`).
  StaffCapability.managePhoneOptOuts: <PermissionKey>{
    PermissionKey.phoneView,
    PermissionKey.phoneSend,
  },
  StaffCapability.manageFees: <PermissionKey>{PermissionKey.settingsFees},
  // [StaffCapability.accessAllBranches] is reach, not a feature: no key.
  StaffCapability.inviteToApp: <PermissionKey>{PermissionKey.membersAppInvite},
  StaffCapability.bulkInviteToApp: <PermissionKey>{
    PermissionKey.membersAppInviteBulk,
  },
  // The Requests destination is `members.view` (the console's
  // `/members/requests`); its buttons carry their own keys.
  StaffCapability.handleMemberRequests: <PermissionKey>{
    PermissionKey.membersView,
  },
  StaffCapability.managePins: <PermissionKey>{PermissionKey.membersPin},
  StaffCapability.editMembers: <PermissionKey>{PermissionKey.membersEdit},
  StaffCapability.issueMemberCards: <PermissionKey>{PermissionKey.cardsView},
  StaffCapability.adjustMembership: <PermissionKey>{
    PermissionKey.membershipsAdjust,
  },
  StaffCapability.reversePayment: <PermissionKey>{
    PermissionKey.paymentsReverse,
  },
  StaffCapability.workVisitorCallbacks: <PermissionKey>{
    PermissionKey.visitorsManage,
  },
  StaffCapability.deleteVisitor: <PermissionKey>{PermissionKey.visitorsManage},
  StaffCapability.editStaff: <PermissionKey>{
    PermissionKey.staffView,
    PermissionKey.staffEdit,
  },
  StaffCapability.replyFromPhone: <PermissionKey>{
    PermissionKey.phoneView,
    PermissionKey.phoneReply,
  },
  // [StaffCapability.viewBranchList]: no key (see its doc).
  StaffCapability.manageRoles: <PermissionKey>{
    PermissionKey.staffView,
    PermissionKey.rolesManage,
  },
  StaffCapability.manageDevices: <PermissionKey>{PermissionKey.settingsDevices},
  StaffCapability.manageSimModem: <PermissionKey>{
    PermissionKey.settingsDevices,
  },
};

/// The keys [capability] needs (all of them); empty when it needs none.
Set<PermissionKey> permissionsFor(StaffCapability capability) =>
    _permissionsByCapability[capability] ?? const <PermissionKey>{};

/// What [role] is offered once its gym role's [permissions] are applied:
/// [capabilitiesFor] with every capability whose keys are not all held taken
/// away. `null` [permissions] means "not known yet" and leaves the role map
/// as it is -- the database still refuses whatever the role lacks -- except
/// for a front desk's [_needsKnownPermissions].
Set<StaffCapability> capabilitiesWithPermissions(
  StaffRole role,
  Set<PermissionKey>? permissions,
) {
  final Set<StaffCapability> base = capabilitiesFor(role);
  if (permissions == null) {
    return role == StaffRole.frontDesk
        ? base.difference(_needsKnownPermissions)
        : base;
  }
  return Set<StaffCapability>.unmodifiable(
    base.where(
      (StaffCapability capability) =>
          permissionsFor(capability).every(permissions.contains),
    ),
  );
}

/// What the signed-in staff member is offered. Empty for a non-staff or
/// unresolved session, so a widget that gates on a capability fails closed.
///
/// The base role decides the ceiling and the gym role's permission keys
/// (`staffPermissionsProvider`, from `get_my_permissions()`) narrow it; see
/// [capabilitiesWithPermissions] for what happens while they are unknown.
final staffCapabilitiesProvider = Provider<Set<StaffCapability>>((ref) {
  final role = ref.watch(staffRoleProvider);
  if (role == null) return const <StaffCapability>{};
  return capabilitiesWithPermissions(role, ref.watch(staffPermissionsProvider));
});
