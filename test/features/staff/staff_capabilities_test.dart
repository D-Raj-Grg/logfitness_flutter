// PLANNING.md §4 as an assertion. If the table in `staff_capabilities.dart`
// drifts from the spec, this fails before a screen does.
//
// It checks both halves of every row -- what a role holds AND what it does
// not -- because a capability model only ever fails in the second direction.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/staff/permission_key.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

void main() {
  group('PLANNING.md §4', () {
    test('front_desk: check-in, payment, walk-in, renewals, collection', () {
      expect(capabilitiesFor(StaffRole.frontDesk), <StaffCapability>{
        StaffCapability.checkIn,
        StaffCapability.collectPayment,
        StaffCapability.walkInSignup,
        StaffCapability.renewMembership,
        StaffCapability.viewTodaysCollection,
        StaffCapability.lookUpMember,
        // Added 2026-09-11. The database already permits it
        // (`jwt_can_serve_members` is {owner, manager, front_desk} and
        // `set_member_left` is security invoker) and the console already
        // allows it, so refusing it here hid the action from the only person
        // who learns that someone has left.
        StaffCapability.recordDeparture,
        // 2026-12-10 owner decision: archive and restore, from `members.edit`.
        StaffCapability.manageMembers,
        // Added 2026-09-12 with the notification surfaces. Transcribed from
        // `member_message_target`, which gates on {owner, manager, front_desk}
        // itself: the desk is who chases dues, and the member standing at the
        // counter owing money is the one the nightly sweep already missed.
        StaffCapability.sendMemberMessage,
        // Added 2026-09-18 with announcements. Transcribed from
        // `jwt_can_announce()`, which admits {owner, manager, front_desk}: the
        // desk is who is standing there on the morning the gym has to say it
        // is shut. The reach does not widen with the role --
        // `announcement_branch_scope` bounds a desk to its own branches, and a
        // desk with none is refused outright.
        StaffCapability.sendAnnouncement,
        // Added 2026-12-10 with the Cards destination. Transcribed from the
        // three card stock RPCs, which gate on `jwt_can_serve_members()`.
        StaffCapability.manageCards,
        // Task 4.4. `member_pin_authorize` gates `app_invite_preview` and
        // `invite_member_to_app` on `jwt_can_serve_members()`, which is
        // {owner, manager, front_desk}; the console's `DESK_ROLES`.
        StaffCapability.inviteToApp,
        // Added 2026-12-10 (Task 4.1). `handle_renewal_request` gates on
        // `jwt_can_serve_members()` = {owner, manager, front_desk}, and the
        // console's /members/requests is requireRole of the same three.
        StaffCapability.handleMemberRequests,
        // Added 2026-12-10 (Task 4.2). `member_pin_authorize` admits
        // `jwt_can_serve_members()`.
        StaffCapability.managePins,
        // 2026-12-10 owner decision: allowed to front_desk by the permission
        // catalogue, then narrowed by the gym role's keys.
        StaffCapability.freezeMembership,
        StaffCapability.cancelMembership,
        StaffCapability.refundPayment,
        // Task 3.5 split these out of broader entries above, one per
        // permission key. `public.permissions.allowed_roles` has front_desk
        // on all four keys: `members.edit`, `cards.view`, `visitors.manage`
        // and `checkin.view`.
        StaffCapability.editMembers,
        StaffCapability.issueMemberCards,
        StaffCapability.workVisitorCallbacks,
        StaffCapability.viewCheckIns,
      });
    });

    test('a desk gets departure and archive only from members.edit', () {
      const record = <StaffCapability>{
        StaffCapability.recordDeparture,
        StaffCapability.manageMembers,
      };

      expect(
        capabilitiesWithPermissions(
          StaffRole.frontDesk,
          null,
        ).intersection(record),
        isEmpty,
      );
      expect(
        capabilitiesWithPermissions(StaffRole.frontDesk, <PermissionKey>{
          PermissionKey.membersEdit,
        }).intersection(record),
        record,
      );
    });

    test('a desk gets freeze, cancel and refund only from its keys', () {
      const money = <StaffCapability>{
        StaffCapability.freezeMembership,
        StaffCapability.cancelMembership,
        StaffCapability.refundPayment,
      };

      expect(
        capabilitiesWithPermissions(
          StaffRole.frontDesk,
          null,
        ).intersection(money),
        isEmpty,
      );
      expect(
        capabilitiesWithPermissions(StaffRole.frontDesk, <PermissionKey>{
          PermissionKey.paymentsRefund,
        }).intersection(money),
        <StaffCapability>{StaffCapability.refundPayment},
      );
      expect(
        capabilitiesWithPermissions(StaffRole.manager, null).containsAll(money),
        isTrue,
      );
    });

    test(
      'numbering a run of cards is a purchasing decision, not the desk\'s',
      () {
        // `create_card_stock_range` raises "Only owners and managers can number
        // cards". The desk handles cards; it does not order them.
        expect(
          capabilitiesFor(StaffRole.frontDesk),
          isNot(contains(StaffCapability.numberCards)),
        );
        expect(
          capabilitiesFor(StaffRole.manager),
          contains(StaffCapability.numberCards),
        );
        expect(
          capabilitiesFor(StaffRole.owner),
          contains(StaffCapability.numberCards),
        );
        // A trainer holds neither half of the card surface.
        expect(
          capabilitiesFor(StaffRole.trainer),
          isNot(contains(StaffCapability.manageCards)),
        );
      },
    );

    test('inviting many at once is the manager row, not the front desk', () {
      // `app_invite_bulk_count` and `invite_members_to_app_bulk` raise
      // `insufficient_privilege` for anyone but an owner or a manager.
      expect(
        capabilitiesFor(StaffRole.manager),
        contains(StaffCapability.bulkInviteToApp),
      );
      expect(
        capabilitiesFor(StaffRole.owner),
        contains(StaffCapability.bulkInviteToApp),
      );
      expect(
        capabilitiesFor(StaffRole.frontDesk),
        isNot(contains(StaffCapability.bulkInviteToApp)),
      );
      expect(
        capabilitiesFor(StaffRole.trainer),
        isNot(contains(StaffCapability.inviteToApp)),
      );
    });

    test('a departure is not a cancellation', () {
      // Cancelling voids an entitlement someone paid for; recording a
      // departure writes down a fact and is reversible. Keeping them one
      // capability is what put mark-as-left behind a manager.
      final frontDesk = capabilitiesFor(StaffRole.frontDesk);
      expect(frontDesk, contains(StaffCapability.recordDeparture));
      expect(frontDesk, contains(StaffCapability.cancelMembership));
    });

    test('trainer: the visitor log and the attendance log, no till', () {
      expect(capabilitiesFor(StaffRole.trainer), <StaffCapability>{
        StaffCapability.walkInSignup,
        StaffCapability.viewCheckIns,
      });
    });

    test('manager: everything front desk can do, plus the manager row', () {
      final manager = capabilitiesFor(StaffRole.manager);

      expect(manager, containsAll(capabilitiesFor(StaffRole.frontDesk)));
      expect(
        manager,
        containsAll(<StaffCapability>[
          StaffCapability.manageMembers,
          StaffCapability.freezeMembership,
          StaffCapability.cancelMembership,
          StaffCapability.refundPayment,
          StaffCapability.viewBranchReports,
        ]),
      );
      // A manager is branch-scoped; only an owner reaches the whole org.
      expect(manager, isNot(contains(StaffCapability.accessAllBranches)));
    });

    test('owner: manager capability, widened to every branch', () {
      final owner = capabilitiesFor(StaffRole.owner);

      expect(owner, containsAll(capabilitiesFor(StaffRole.manager)));
      expect(owner, contains(StaffCapability.accessAllBranches));
      expect(
        owner.difference(capabilitiesFor(StaffRole.manager)),
        <StaffCapability>{
          StaffCapability.accessAllBranches,
          // The one exception to "reach, not a different job", and it is the
          // database's exception rather than this file's: every policy on
          // notification_providers, notification_rules and
          // notification_templates is owner-only, so a manager offered the
          // screen would be refused 42501 by the RPC behind every button on
          // it.
          StaffCapability.configureNotifications,
          // The same shape: the "owners update their own org" policy on orgs
          // is owner-only, so the gym profile and preferences are the
          // owner's, not the manager's.
          StaffCapability.manageOrgProfile,
          // And again: `phone_set_opt_out` raises 42501 for anyone but the
          // owner, so the opt-out list is read by a manager and changed by
          // the owner.
          StaffCapability.managePhoneOptOuts,
          // `fees` INSERT and UPDATE require jwt_is_owner(): pricing the gym is
          // the owner's call. Every seller reads the catalogue to quote a
          // sale, which is why this gates the screen and not the data.
          StaffCapability.manageFees,
          // `roles.manage` has `allowed_roles = {owner}`.
          StaffCapability.manageRoles,
          // `set_device_sms_modem` is the owner's: a modem reads every SMS.
          StaffCapability.manageSimModem,
          // PLANNING.md §4. Stricter than the database, whose delete policy
          // on `visitors` also admits a manager at their own branches
          // (TASKS.md, Discovered).
          StaffCapability.deleteVisitor,
        },
        reason:
            'an owner is a manager with reach, plus the gateway keys, the '
            'gym profile, the fees catalogue, the SIM opt-out list, Users & '
            'Roles and deleting visitors',
      );
    });

    test('the manager row never reaches front desk or trainer', () {
      const destructive = <StaffCapability>[
        StaffCapability.adjustMembership,
        StaffCapability.reversePayment,
        StaffCapability.viewBranchReports,
        StaffCapability.accessAllBranches,
      ];

      for (final role in <StaffRole>[StaffRole.frontDesk, StaffRole.trainer]) {
        for (final capability in destructive) {
          expect(
            capabilitiesFor(role),
            isNot(contains(capability)),
            reason: '${role.wire} must not be offered ${capability.name}',
          );
        }
      }
    });

    test('every staff_role has a row -- an unmapped role sees nothing', () {
      for (final role in StaffRole.values) {
        expect(
          capabilitiesFor(role),
          isNotEmpty,
          reason: '${role.wire} would land in an empty shell',
        );
      }
    });
  });

  group('the notification capabilities (2026-09-12, 2026-09-18)', () {
    // Four capabilities, four different gates upstream, and they are not
    // the same set. Each is transcribed from whatever actually refuses --
    // a guard function, a console route, or an RLS policy -- rather than from
    // a guess about who "should" see a screen.
    const notification = <StaffCapability>[
      StaffCapability.sendMemberMessage,
      StaffCapability.sendAnnouncement,
      StaffCapability.viewNotificationLog,
      StaffCapability.configureNotifications,
    ];

    test('a trainer holds none of the four', () {
      // `member_message_target` refuses a trainer outright, and a trainer has
      // no reason to read a delivery log or hold the gateway keys.
      final trainer = capabilitiesFor(StaffRole.trainer);

      for (final capability in notification) {
        expect(
          trainer,
          isNot(contains(capability)),
          reason: 'trainer must not be offered ${capability.name}',
        );
      }
    });

    test('front desk sends messages and announces, and nothing else', () {
      final frontDesk = capabilitiesFor(StaffRole.frontDesk);

      expect(frontDesk, contains(StaffCapability.sendMemberMessage));
      // 2026-09-18: a broadcast, bounded to their own branches by
      // `announcement_branch_scope` rather than by this set.
      expect(frontDesk, contains(StaffCapability.sendAnnouncement));
      // The desk sells the renewal; it does not audit whether the chain's SMS
      // credits are running out, and it certainly does not hold the token.
      expect(frontDesk, isNot(contains(StaffCapability.viewNotificationLog)));
      expect(
        frontDesk,
        isNot(contains(StaffCapability.configureNotifications)),
      );
    });

    test('a manager reads the log but does not configure the gateway', () {
      final manager = capabilitiesFor(StaffRole.manager);

      expect(manager, contains(StaffCapability.sendMemberMessage));
      expect(manager, contains(StaffCapability.sendAnnouncement));
      // Matching the console's requireRole('owner', 'manager') on
      // /notifications.
      expect(manager, contains(StaffCapability.viewNotificationLog));
      // Owner-only RLS on all three notification tables. Worth stating twice:
      // a manager *reading* notification_providers gets an empty list rather
      // than a refusal, so anything derived from "has this org got a gateway"
      // has to be gated on configureNotifications, or a manager is told a gym
      // with three gateways has none.
      expect(manager, isNot(contains(StaffCapability.configureNotifications)));
    });

    test('an owner holds all four', () {
      expect(capabilitiesFor(StaffRole.owner), containsAll(notification));
    });

    test('each capability is held by exactly the roles it names', () {
      Set<StaffRole> holdersOf(StaffCapability capability) => StaffRole.values
          .where((role) => capabilitiesFor(role).contains(capability))
          .toSet();

      expect(holdersOf(StaffCapability.sendMemberMessage), <StaffRole>{
        StaffRole.owner,
        StaffRole.manager,
        StaffRole.frontDesk,
      });
      expect(holdersOf(StaffCapability.viewNotificationLog), <StaffRole>{
        StaffRole.owner,
        StaffRole.manager,
      });
      expect(holdersOf(StaffCapability.configureNotifications), <StaffRole>{
        StaffRole.owner,
      });
      // The gym SIM's inbox: `phone_conversations`, `phone_thread` and
      // `phone_send` are owner and manager (a front desk gets 42501), and
      // `phone_set_opt_out` is the owner's alone.
      expect(holdersOf(StaffCapability.usePhone), <StaffRole>{
        StaffRole.owner,
        StaffRole.manager,
      });
      expect(holdersOf(StaffCapability.managePhoneOptOuts), <StaffRole>{
        StaffRole.owner,
      });
    });
  });

  test('manageStaff is owner and manager, as /staff requireRole', () {
    expect(
      StaffRole.values
          .where(
            (role) =>
                capabilitiesFor(role).contains(StaffCapability.manageStaff),
          )
          .toSet(),
      <StaffRole>{StaffRole.owner, StaffRole.manager},
    );
  });

  test('manageStaffCards is owner and manager, as the card RPCs', () {
    expect(
      StaffRole.values
          .where(
            (role) => capabilitiesFor(
              role,
            ).contains(StaffCapability.manageStaffCards),
          )
          .toSet(),
      <StaffRole>{StaffRole.owner, StaffRole.manager},
    );
  });

  group('member requests (2026-12-10)', () {
    Set<StaffRole> holdersOf(StaffCapability capability) => StaffRole.values
        .where((role) => capabilitiesFor(role).contains(capability))
        .toSet();

    test('desk and up handle requests; a trainer does not', () {
      expect(holdersOf(StaffCapability.handleMemberRequests), <StaffRole>{
        StaffRole.owner,
        StaffRole.manager,
        StaffRole.frontDesk,
      });
    });

    test('desk and up manage app PINs; a trainer never does', () {
      expect(holdersOf(StaffCapability.managePins), <StaffRole>{
        StaffRole.owner,
        StaffRole.manager,
        StaffRole.frontDesk,
      });
    });
  });

  group('the gym schedule (2026-12-10)', () {
    test('owner and manager hold it, and nobody else', () {
      // `add_org_holiday` and `remove_org_holiday` admit owner and manager,
      // and `set_org_setting` admits a manager for the one key `weekly_off`.
      final Set<StaffRole> holders = StaffRole.values
          .where(
            (role) => capabilitiesFor(
              role,
            ).contains(StaffCapability.manageGymSchedule),
          )
          .toSet();

      expect(holders, <StaffRole>{StaffRole.owner, StaffRole.manager});
    });
  });
}
