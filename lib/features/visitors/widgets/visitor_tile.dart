// One row of the visitor log.
//
// Three lines, one job each, so the eye can skim down the left edge:
//   1. who, and when they came in
//   2. the number to ring (the identity anchor, PLANNING.md section 5)
//   3. where they stand: status mark, kind, and the note if there is one
// Call and text sit in their own right-hand column, each a 48dp target, so a
// desk working down the list never has to open a row to ring someone.
//
// A visit booked in the members' app adds to that rather than replacing it: an
// "App" badge by the name, the day they WANT to come in place of the day they
// came, the staff-only hints ("Matches member M00094", "Visited before"), and
// -- until the desk taps it -- an Arrived button where the SMS menu would be.
// An un-arrived booking gets no SMS menu at all: `visitor_message_target`
// refuses one, so offering it would be offering a button that can only fail.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitor_booking.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/features/common/list_kit.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_app_badge.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_labels.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_status_badge.dart';

/// What a row's overflow menu offers. Mirrors the console's visitor row menu
/// in `components/visitors/visitor-table.tsx`.
enum VisitorRowAction {
  /// One tap, no sheet: the gym's own wording, rendered in Postgres, sent as
  /// it stands.
  sendWelcome,

  /// The sheet, for anything that needs saying differently.
  sendMessage,
}

class VisitorTile extends StatelessWidget {
  const VisitorTile({
    required this.visitor,
    this.onTap,
    this.onCall,
    this.onRowAction,
    this.onArrived,
    this.arrivedBusy = false,
    this.hint,
    this.onOpenMember,
    this.today,
    super.key,
  });

  final Visitor visitor;
  final VoidCallback? onTap;

  /// Dialling is the whole point of an open row, so it is one tap from the
  /// list rather than one tap from a detail screen.
  final ValueChanged<String>? onCall;

  /// The row's SMS menu. Null hides it -- the capability is checked by the
  /// caller, and the menu is never offered on a converted visitor because
  /// `send_visitor_notification` refuses one, nor on an app booking that has
  /// not arrived because `visitor_message_target` does.
  final ValueChanged<VisitorRowAction>? onRowAction;

  /// The Arrived button. Null hides it -- the caller checks the role -- and it
  /// is only ever drawn on a booking still waiting to arrive.
  final VoidCallback? onArrived;

  /// A write is in flight: the button stays where it is, disabled, so the row
  /// does not jump under the thumb that just pressed it.
  final bool arrivedBusy;

  /// What the desk should know before ringing an app booking back. Null for a
  /// row that has none.
  final AppBookingHint? hint;

  /// Opens the member a booking's number matches, by member id.
  final ValueChanged<String>? onOpenMember;

  /// The gym's today, for "Today" / "Yesterday" and for "Wants to visit"
  /// against "Wanted to visit". Defaults to the org's own today; a test passes
  /// one.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final hasNote = visitor.note != null && visitor.note!.trim().isNotEmpty;
    final showCall = onCall != null && visitor.isOpen;
    final pending = visitor.isPendingAppBooking;
    final showSms = onRowAction != null && !visitor.isConverted && !pending;
    final showArrived = onArrived != null && pending;
    final member = hint?.member;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Brand.spaceMd,
          kListRowVerticalPadding,
          // The SMS glyph sits 12 px inside its button; this puts it on the
          // 16 px gutter.
          showSms ? Brand.spaceXs : Brand.spaceMd,
          kListRowVerticalPadding,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                visitor.fullName,
                                style: theme.textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (visitor.isAppBooking) ...<Widget>[
                              const SizedBox(width: Brand.spaceSm),
                              const VisitorAppBadge(),
                            ],
                          ],
                        ),
                      ),
                      // A booking still to come carries its date on a line of
                      // its own below ("Wants to visit ..."): the day printed
                      // here, unlabelled, would read as a day they came.
                      if (!pending) ...<Widget>[
                        const SizedBox(width: Brand.spaceSm),
                        Text(
                          _visitedLabel(
                            visitor.visitedOn,
                            today ?? todayInOrgTimezone(),
                          ),
                          style: muted,
                          maxLines: 1,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: Brand.spaceXs),
                  Text(
                    visitor.phone,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (pending)
                    Padding(
                      padding: const EdgeInsets.only(top: Brand.spaceXs),
                      child: _VisitLine(
                        label: visitDateLabel(
                          visitor,
                          today ?? todayInOrgTimezone(),
                        ),
                        date: formatPlainDate(visitor.visitedOn),
                      ),
                    ),
                  const SizedBox(height: Brand.spaceXs),
                  Row(
                    children: <Widget>[
                      VisitorStatusDot(visitor.status),
                      const SizedBox(width: Brand.spaceSm),
                      Flexible(
                        child: Text(
                          '${visitorStatusLabel(visitor.status)} · '
                          '${visitorKindLabel(visitor.kind)}',
                          style: muted,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (hasNote)
                    Padding(
                      padding: const EdgeInsets.only(top: Brand.spaceXs),
                      child: Text(
                        visitor.note!,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (member != null)
                    InkWell(
                      key: ValueKey<String>('visitor-member-${visitor.id}'),
                      onTap: onOpenMember == null
                          ? null
                          : () => onOpenMember!(member.id),
                      child: Padding(
                        padding: const EdgeInsets.only(top: Brand.spaceXs),
                        child: Text(
                          'Matches member ${member.memberCode}',
                          style: muted?.copyWith(
                            decoration: onOpenMember == null
                                ? null
                                : TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  if (hint?.visitedBefore ?? false)
                    Padding(
                      padding: const EdgeInsets.only(top: Brand.spaceXs),
                      child: Text('Visited before', style: muted),
                    ),
                ],
              ),
            ),
            if (showCall)
              IconButton.filledTonal(
                onPressed: () => onCall!(visitor.phone),
                icon: const Icon(Icons.phone_outlined),
                tooltip: 'Call ${visitor.fullName}',
                // A small circle inside a 48dp target, so it does not tower
                // over the three lines beside it.
                iconSize: 20,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(Brand.spaceXl + Brand.spaceXs),
                  padding: const EdgeInsets.all(Brand.spaceSm),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
              ),
            if (showArrived)
              Padding(
                padding: const EdgeInsets.only(left: Brand.spaceXs),
                // One tap, no confirmation: it is the first thing the desk
                // does when someone who booked walks in, and the welcome SMS
                // (if the gym's rule is on) goes out with it.
                child: FilledButton.tonal(
                  key: ValueKey<String>('visitor-arrived-${visitor.id}'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: arrivedBusy ? null : onArrived,
                  child: Text(arrivedBusy ? 'Working…' : 'Arrived'),
                ),
              ),
            if (showSms)
              PopupMenuButton<VisitorRowAction>(
                key: ValueKey<String>('visitor-sms-${visitor.id}'),
                icon: const Icon(Icons.sms_outlined),
                iconSize: 24,
                tooltip: 'Text ${visitor.fullName}',
                constraints: const BoxConstraints(minWidth: 48),
                onSelected: onRowAction,
                itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<VisitorRowAction>>[
                      const PopupMenuItem<VisitorRowAction>(
                        value: VisitorRowAction.sendWelcome,
                        child: Text('Send welcome SMS'),
                      ),
                      const PopupMenuItem<VisitorRowAction>(
                        value: VisitorRowAction.sendMessage,
                        child: Text('Send message…'),
                      ),
                    ],
              ),
          ],
        ),
      ),
    );
  }
}

/// "Today", "Yesterday", else the date. `visited_on` is a calendar day, so it
/// is compared and formatted without a timezone shift -- see plain_date.dart.
String _visitedLabel(DateTime visitedOn, DateTime today) =>
    switch (daysBetween(visitedOn, today)) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => formatPlainDate(visitedOn),
    };

/// "Wants to visit 12 Dec 2026" -- the day a booking is for, labelled so it
/// cannot be read as a day the person came. A day already gone reads "Wanted
/// to visit" and recedes: the desk's cue to clear it, not to act on it.
class _VisitLine extends StatelessWidget {
  const _VisitLine({required this.label, required this.date});

  final String label;
  final String date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final upcoming = label == kWantsToVisit;

    return Text(
      '$label $date',
      style: theme.textTheme.bodySmall?.copyWith(
        color: upcoming ? scheme.primary : scheme.onSurfaceVariant,
        fontWeight: upcoming ? FontWeight.w600 : null,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
