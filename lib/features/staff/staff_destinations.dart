// The staff shell's navigation table — the Dart analogue of the web
// console's `components/app/nav-items.ts`. Adding a destination is one entry
// in [staffDestinations]; nothing else in the shell needs to change.
//
// Filtering here is for clarity, not for security. See
// `staff_capabilities.dart` for the full statement of that rule: RLS is what
// actually refuses, and its refusal must always be rendered.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/attendance/check_in_screen.dart';
import 'package:logfitness_flutter/features/attendance/who_came_screen.dart';
import 'package:logfitness_flutter/features/cards/cards_screen.dart';
import 'package:logfitness_flutter/features/members/member_list_screen.dart';
import 'package:logfitness_flutter/features/notifications/messages_screen.dart';
import 'package:logfitness_flutter/features/settings/settings_screen.dart';
import 'package:logfitness_flutter/features/payments/arrears_screen.dart';
import 'package:logfitness_flutter/features/payments/collection_sheet_screen.dart';
import 'package:logfitness_flutter/features/phone/inbox_screen.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';

import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/requests/requests_screen.dart';
import 'package:logfitness_flutter/features/staff/staff_badge_refresh.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_list_screen.dart';
import 'package:logfitness_flutter/features/visitors/visitor_log_screen.dart';

/// The labelled sections of the side menu, in the order they are shown.
enum StaffDestinationGroup {
  daily('Front desk'),
  insight('Reports and messages'),
  account('Account');

  const StaffDestinationGroup(this.label);
  final String label;
}

/// One place a staff member can go.
@immutable
class StaffDestination {
  const StaffDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.requires,
    this.requiresAny,
    this.builder,
    this.badge,
    this.group = StaffDestinationGroup.daily,
  });

  /// Stable identifier, used as the widget key and in tests. Never shown.
  final String id;

  /// The label under the bottom-bar icon and in the side menu.
  final String label;

  final IconData icon;
  final IconData selectedIcon;

  /// The capability a role must hold to be offered this destination. `null`
  /// means every staff role sees it.
  final StaffCapability? requires;

  /// Any one of these is enough, for a destination that hosts more than one
  /// thing behind one label.
  ///
  /// Messages is the reason it exists: the delivery log is owner-and-manager
  /// and announcements reach the front desk, so gating the destination on
  /// either one alone hides a tab from somebody who holds it. The screen then
  /// renders only the tabs the caller actually holds -- see
  /// `messages_screen.dart`.
  final Set<StaffCapability>? requiresAny;

  /// The screen behind this destination. `null` until the sub-project that
  /// owns it lands (TASKS.md, "Staff parity programme"), at which point the
  /// shell renders [StaffPlaceholderScreen] instead — so adding a
  /// destination stays a single entry here whether or not its screen exists.
  final Widget Function()? builder;

  /// A count to show on this destination's icon -- pending requests, say --
  /// in the side menu and, for a destination on it, the bottom bar. `null`
  /// (the default) means this destination never carries a badge.
  ///
  /// Called while the menu or bar builds, with that widget's [WidgetRef], so
  /// the hook may `ref.watch` a provider and the badge then follows it. It
  /// returns `null` or `0` for "nothing to show": the badge is hidden rather
  /// than rendered as a zero.
  ///
  /// A top-level function rather than a closure, for the same reason as
  /// [builder]: it keeps [staffDestinations] `const`.
  final int? Function(WidgetRef ref)? badge;

  /// Which labelled section of the side menu this belongs to.
  final StaffDestinationGroup group;

  /// Whether [capabilities] is offered this destination.
  bool isVisibleTo(Set<StaffCapability> capabilities) {
    // [requiresAny], when given, is the whole rule. Falling through to the
    // `requires == null` branch after it fails would read as "no requirement"
    // and offer the destination to every role -- which is how a trainer was
    // briefly offered Messages.
    final Set<StaffCapability>? any = requiresAny;
    if (any != null) return any.any(capabilities.contains);
    return requires == null || capabilities.contains(requires);
  }
}

/// Every staff destination, in the order they are offered.
///
/// Ordering is load-bearing in two ways. [primaryDestinations] takes the
/// first few visible entries for the bottom bar, so the most-used counter
/// screens are listed first and a destination that should be reachable only
/// from the side menu (Check-in, today) is declared after them. And the side
/// menu lists everything visible, grouped by [StaffDestination.group] and in
/// declaration order within a group. The eventual target is parity with the
/// console's ~19 routes (TASKS.md, "Staff parity programme"), which is why the
/// tail of this list is expected to grow and why the bar is computed rather
/// than hand-maintained.
const List<StaffDestination> staffDestinations = <StaffDestination>[
  // Members is first because it is what the shell opens on: the record is
  // the thing every other counter task starts from — renew, collect, freeze,
  // record a departure — and it is the one screen no staff role is without.
  StaffDestination(
    id: 'members',
    label: 'Members',
    icon: Icons.people_outline,
    selectedIcon: Icons.people,
    requires: StaffCapability.lookUpMember,
    builder: _membersScreen,
  ),
  StaffDestination(
    id: 'visitors',
    label: 'Visitors',
    icon: Icons.meeting_room_outlined,
    selectedIcon: Icons.meeting_room,
    requires: StaffCapability.walkInSignup,
    builder: _visitorsScreen,
    // App bookings nobody has acted on yet (Task 2.4).
    badge: visitorsBadge,
  ),
  StaffDestination(
    id: 'collection',
    label: 'Collection',
    icon: Icons.payments_outlined,
    selectedIcon: Icons.payments,
    requires: StaffCapability.viewTodaysCollection,
    builder: _collectionScreen,
  ),
  // Trainers have no other destination — PLANNING.md §4 gives them classes
  // and nothing else — so this entry is what keeps their shell from being
  // empty. It is not in the brief's initial list; it is in §4.
  StaffDestination(
    id: 'classes',
    label: 'Classes',
    icon: Icons.event_outlined,
    selectedIcon: Icons.event,
    requires: StaffCapability.manageOwnClasses,
  ),
  // Arrears is the only report built, and it is the one a counter acts on
  // rather than reads, so it is what Reports opens on. Phase 6's ranged
  // collection and expiring-soon dashboards land beside it later; when they
  // do this becomes an index and arrears becomes a row in it.
  StaffDestination(
    id: 'reports',
    label: 'Reports',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart,
    group: StaffDestinationGroup.insight,
    requires: StaffCapability.viewBranchReports,
    builder: _reportsScreen,
  ),
  // "Messages", not "Notifications", and the difference is not cosmetic: on a
  // phone "Notifications" is what the operating system's own shade is called,
  // so a destination by that name reads as app settings — permissions, badges,
  // alerts — rather than as the SMS the gym sent a member last night. The
  // console can call it Notifications because a browser has no such shade.
  //
  // Being declared after the bar's four slots is correct rather than a
  // compromise: this is a screen the desk *reads* — did last night's
  // reminders go out — not one it works from, so for an owner it lives in the
  // side menu. (A front desk has no Reports, so Messages is its fourth tab.)
  StaffDestination(
    id: 'notifications',
    label: 'Messages',
    icon: Icons.sms_outlined,
    selectedIcon: Icons.sms,
    group: StaffDestinationGroup.insight,
    requiresAny: <StaffCapability>{
      StaffCapability.viewNotificationLog,
      StaffCapability.sendAnnouncement,
    },
    builder: _messagesScreen,
  ),
  // The gym SIM as a phone: the SMS members text back, the calls nobody
  // answered, the numbers that get no offers. It is not "Messages" above, which
  // is what the gym *sent*; this is what came *in*, and the reply box. Drawer
  // only, by ordering (declared after the bar's four), owner and manager only
  // (`usePhone`). The badge is unread texts plus unseen calls; when and how it
  // is re-read is written on `phoneBadge`'s file.
  StaffDestination(
    id: kPhoneDestinationId,
    label: 'Phone',
    icon: Icons.phone_outlined,
    selectedIcon: Icons.phone,
    group: StaffDestinationGroup.insight,
    requires: StaffCapability.usePhone,
    badge: phoneBadge,
    builder: _phoneScreen,
  ),
  // Side menu only, by ordering: this is declared after the first four
  // destinations every role is offered, so it never takes a bar slot and
  // never becomes the shell's landing screen. The counter's phone is not the
  // door: check-in happens on the scanner/kiosk, and when it did take a bar
  // slot an owner signing in landed on a check-in console and a keyboard
  // instead of their members. `staff_shell_test.dart` pins this per role.
  StaffDestination(
    id: 'check-in',
    label: 'Check-in',
    icon: Icons.qr_code_scanner_outlined,
    selectedIcon: Icons.qr_code_scanner,
    requires: StaffCapability.checkIn,
    builder: _checkInScreen,
  ),
  // Who came is the log the check-in console does not keep: every check-in for
  // a day or a run of days, with the true count. It reads, and it is declared
  // after the first four destinations every role is offered, so like Check-in
  // it is reached from the side menu and never takes a bar slot. The console's
  // `/check-in/history` takes any staff role; this app offers it with
  // Check-in, because it is the same desk's follow-up to it and a trainer's
  // shell is classes only (`staff_shell_test.dart` pins that).
  StaffDestination(
    id: 'who-came',
    label: 'Who came',
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check,
    group: StaffDestinationGroup.insight,
    // `checkin.view`, as the console's `/check-in/history`; same people as
    // Check-in otherwise.
    requires: StaffCapability.viewCheckIns,
    builder: _whoCameScreen,
  ),
  // Side menu only, by the same ordering: the desk reaches for a card when a
  // member asks for one or hands one back, which is a thing it does from a
  // member's profile or this list, not the screen it works from all day. The
  // console lists Cards beside Members; here it follows Check-in, which is
  // also a lookup by something the desk is holding.
  StaffDestination(
    id: 'cards',
    label: 'Cards',
    icon: Icons.credit_card_outlined,
    selectedIcon: Icons.credit_card,
    requires: StaffCapability.manageCards,
    builder: _cardsScreen,
  ),
  // Staff administration, moved here from the console by an owner decision
  // on 2026-12-10 (CLAUDE.md, "Scope discipline"). Side menu only, by
  // ordering: it is declared after every role's first four destinations, so
  // it never takes a bar slot. Owners and managers (`manageStaff`); RLS
  // bounds a manager to front desk and trainers at their own branches.
  StaffDestination(
    id: 'staff',
    label: 'Staff',
    icon: Icons.badge_outlined,
    selectedIcon: Icons.badge,
    group: StaffDestinationGroup.account,
    requires: StaffCapability.manageStaff,
    builder: _staffScreen,
  ),
  // What members asked for from outside the counter: renewals from the card
  // balance page and new PINs from the LOG Fitness app. Side menu only, by ordering -- declared after every role's
  // first four -- because the count on its badge is what brings the desk
  // here, not a tap at thumb reach. The console's `/members/requests`.
  StaffDestination(
    id: 'requests',
    label: 'Requests',
    icon: Icons.notifications_active_outlined,
    selectedIcon: Icons.notifications_active,
    requires: StaffCapability.handleMemberRequests,
    builder: _requestsScreen,
    badge: requestsBadge,
  ),
  // Settings is the signed-in person's own account and preferences — sign
  // out, app version, theme — not the org administration the console keeps
  // under `/settings`. Creating branches stays on the web console (CLAUDE.md,
  // "Scope discipline"), and staff administration is its own destination
  // above, so no role is gated out of this one.
  StaffDestination(
    id: 'settings',
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
    group: StaffDestinationGroup.account,
    builder: _settingsScreen,
  ),
];

/// The member list, sub-project C's screen. It replaces the Phase 1 phone
/// lookup panel, which searched one column and could not say which people it
/// was leaving out. A top-level function rather than a closure so
/// [staffDestinations] can stay `const`.
Widget _membersScreen() => const MemberListScreen();

/// This person's own settings. A top-level function rather than a closure so
/// [staffDestinations] can stay `const`.
Widget _settingsScreen() => const SettingsScreen();

/// The counter's check-in console. A top-level function rather than a closure
/// so [staffDestinations] can stay `const`.
Widget _checkInScreen() => const CheckInScreen();

/// The attendance log for a day or a run of days. A top-level function rather
/// than a closure so [staffDestinations] can stay `const`.
Widget _whoCameScreen() => const WhoCameScreen();

/// Printed card stock and who holds a card. A top-level function rather than
/// a closure so [staffDestinations] can stay `const`.
Widget _cardsScreen() => const CardsScreen();

/// The visitor log, sub-project B's screen. A top-level function rather than
/// a closure so [staffDestinations] can stay `const`.
Widget _visitorsScreen() => const VisitorLogScreen();

/// Today's drawer, sub-project D's screen. A top-level function rather than a
/// closure so [staffDestinations] can stay `const`.
Widget _collectionScreen() => const CollectionSheetScreen();

/// Who owes money, sub-project D's other screen. A top-level function rather
/// than a closure so [staffDestinations] can stay `const`.
Widget _reportsScreen() => const ArrearsScreen();

/// The delivery log, sub-project H's screen. A top-level function rather than
/// a closure so [staffDestinations] can stay `const`.
Widget _messagesScreen() => const MessagesScreen();

/// Staff administration. A top-level function rather than a closure so
/// [staffDestinations] can stay `const`.
Widget _staffScreen() => const StaffListScreen();

/// The SIM inbox, Task 5.3's screen. A top-level function rather than a
/// closure so [staffDestinations] can stay `const`.
Widget _phoneScreen() => const PhoneInboxScreen();

/// Member requests. A top-level function rather than a closure so
/// [staffDestinations] can stay `const`.
Widget _requestsScreen() => const RequestsScreen();

/// How many destinations the bottom bar shows; every other destination is
/// reached from the side menu, which lists all of them.
///
/// Four, so the desk's counter screens stay one tap away at thumb reach. The
/// bar does not have a "More" slot any more: the side menu is the way to
/// everything else, so the bar is simply the first four visible destinations
/// (Material 3 allows up to five).
const int maxPrimaryDestinations = 4;

/// The destinations the app offers, as a provider so a test can swap the list
/// (to give one a badge, say) without the shell, the menu and
/// [ActiveStaffDestination] each needing a seam of their own. In the app it is
/// always [staffDestinations].
final staffDestinationsProvider = Provider<List<StaffDestination>>(
  (ref) => staffDestinations,
);

/// The destinations [capabilities] is offered, in declaration order.
///
/// [from] is the list to filter -- [staffDestinations] unless a caller read it
/// from [staffDestinationsProvider].
List<StaffDestination> destinationsFor(
  Set<StaffCapability> capabilities, {
  List<StaffDestination> from = staffDestinations,
}) => from
    .where((destination) => destination.isVisibleTo(capabilities))
    .toList(growable: false);

/// The destinations that get a slot in the bottom bar: the first
/// [maxPrimaryDestinations] of [visible], in declaration order.
///
/// Fewer than that when the role is offered fewer; the shell draws no bar at
/// all for fewer than two, which `NavigationBar` asserts on.
List<StaffDestination> primaryDestinations(List<StaffDestination> visible) =>
    visible.length <= maxPrimaryDestinations
    ? visible
    : visible.sublist(0, maxPrimaryDestinations);

/// [icon] for [destination], wearing its count badge when
/// [StaffDestination.badge] yields a positive number.
///
/// Used by the side menu and the bottom bar, so a destination that is on both
/// shows the same count on both. Must be called while building a widget that
/// owns [ref]: the hook may `ref.watch`, and the badge follows what it
/// watches.
Widget staffDestinationIcon(
  WidgetRef ref,
  StaffDestination destination,
  IconData icon,
) {
  final int count = destination.badge?.call(ref) ?? 0;
  final Icon glyph = Icon(icon);
  return count > 0 ? Badge.count(count: count, child: glyph) : glyph;
}

/// Whether [destination] has a count to show right now. For the shell's menu
/// button, which asks about destinations that are not on the bar. Same rules
/// and same caller requirements as [staffDestinationIcon].
bool staffDestinationHasBadge(WidgetRef ref, StaffDestination destination) =>
    (destination.badge?.call(ref) ?? 0) > 0;
