// The people the desk should act on today, one row per reason (the console's
// `do-today.tsx`). A row opens the people on it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/data/members/member_list_query.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_request.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/domain/format/request_labels.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_navigation.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_providers.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_dial.dart';

class ContactRow {
  const ContactRow({
    required this.name,
    required this.detail,
    this.phone,
    this.memberId,
    this.destination,
  });

  final String name;
  final String detail;
  final String? phone;

  /// The record a tap opens, or else the shell [destination].
  final String? memberId;
  final String? destination;
}

class ContactList {
  const ContactList({
    required this.key,
    required this.title,
    required this.count,
    required this.stake,
    required this.action,
    required this.rows,
    this.moreLabel,
    this.more,
  });

  final String key;
  final String title;
  final int count;
  final String stake;
  final String action;
  final List<ContactRow> rows;
  final String? moreLabel;
  final void Function(WidgetRef ref)? more;
}

String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

String _asked(DateTime at) =>
    'Asked ${relativeTimeLabel(at) ?? formatDate(at)}';

void _toRequests(WidgetRef ref) => openDestination(ref, 'requests');

/// The non-empty lists this person may see, in the console's order.
List<ContactList> contactLists({
  required DashboardAccess access,
  ReportsOverview? overview,
  List<PendingRenewalRequest> renewals = const <PendingRenewalRequest>[],
  List<PendingPinResetRequest> pinResets = const <PendingPinResetRequest>[],
}) {
  final Expiring? expiring = overview?.expiringWithin(7);
  final List<ContactList> lists = <ContactList>[
    if (access.members)
      ContactList(
        key: 'renewals',
        title: 'Renewal requests',
        count: renewals.length,
        stake: 'Waiting for a call',
        action: 'Call them and renew the plan.',
        moreLabel: 'Open requests',
        more: _toRequests,
        rows: <ContactRow>[
          for (final PendingRenewalRequest r in renewals) _renewal(r),
        ],
      ),
    if (access.members && expiring != null)
      ContactList(
        key: 'expiring',
        title: 'Expiring in 7 days',
        count: expiring.count,
        stake: access.reports
            ? '${expiring.truncated ? 'Over ' : ''}'
                  '${formatMoney(expiring.valuePaisa)} in renewals'
            : 'Ask them to renew',
        action: 'Remind them to renew before the plan ends.',
        moreLabel: 'All expiring members',
        more: (WidgetRef ref) => openMembers(ref, MemberListFilter.expiring),
        rows: <ContactRow>[
          for (final OverviewPerson p in expiring.rows)
            _expiring(p, overview!.today, access),
        ],
      ),
    if (access.visitors && overview != null)
      ContactList(
        key: 'enquiries',
        title: 'Walk-ins to follow up',
        count: overview.enquiries.count,
        stake: 'Possible new members',
        action: 'Visited in the last 30 days and still marked new.',
        moreLabel: 'Open visitors',
        more: (WidgetRef ref) => openDestination(ref, 'visitors'),
        rows: <ContactRow>[
          for (final OverviewPerson p in overview.enquiries.rows)
            ContactRow(
              name: p.fullName,
              phone: p.phone,
              destination: 'visitors',
              detail: p.visitedOn == null
                  ? ''
                  : 'Visited ${formatPlainDate(p.visitedOn!)}',
            ),
        ],
      ),
    if (access.members && overview != null)
      ContactList(
        key: 'quiet',
        title: 'Not seen 14+ days',
        count: overview.quiet.count,
        stake: 'Active, but may not renew',
        action: 'Ask how they are and when they are coming next.',
        rows: <ContactRow>[
          for (final OverviewPerson p in overview.quiet.rows)
            ContactRow(
              name: p.fullName,
              phone: p.phone,
              memberId: p.id,
              detail:
                  (p.lastSeenOn == null
                      ? 'No check-in on record · '
                            '${plural(p.daysAbsent, 'day')}'
                      : 'Last seen ${formatPlainDate(p.lastSeenOn!)} · '
                            '${plural(p.daysAbsent, 'day')} ago') +
                  (p.hasCard ? '' : ' · no card'),
            ),
        ],
      ),
    if (access.members)
      ContactList(
        key: 'pin-resets',
        title: 'PIN reset requests',
        count: pinResets.length,
        stake: 'Waiting for a new app PIN',
        action: 'Send them a new PIN from the requests page.',
        moreLabel: 'Open requests',
        more: _toRequests,
        rows: <ContactRow>[
          for (final PendingPinResetRequest r in pinResets)
            ContactRow(
              name: r.member?.fullName ?? 'Unknown member',
              phone: r.member?.phone,
              destination: 'requests',
              detail: <String>[
                _asked(r.request.lastRequestedAt),
                ?r.member?.memberCode,
              ].join(' · '),
            ),
        ],
      ),
  ];
  return lists.where((ContactList l) => l.count > 0).toList(growable: false);
}

ContactRow _renewal(PendingRenewalRequest r) {
  final String? onRecord = r.member?.phone;
  final String? typed = r.request.phone;
  final String? phone = (onRecord?.isNotEmpty ?? false) ? onRecord : typed;
  return ContactRow(
    name: r.member?.fullName ?? 'Unknown member',
    phone: phone,
    memberId: r.request.memberId,
    detail: <String>[
      _asked(r.request.lastRequestedAt),
      ?r.member?.memberCode,
      if (typed != null && typed.isNotEmpty && typed != phone)
        'also gave $typed',
      if (r.request.note?.isNotEmpty ?? false) r.request.note!,
    ].join(' · '),
  );
}

ContactRow _expiring(OverviewPerson p, DateTime today, DashboardAccess access) {
  final int days = daysBetween(today, p.endDate!);
  return ContactRow(
    name: p.fullName,
    phone: p.phone,
    memberId: p.id,
    detail:
        'Ends ${formatPlainDate(p.endDate!)} '
        '(${days == 0 ? 'today' : 'in ${plural(days, 'day')}'}) · '
        '${p.planName ?? ''}'
        // Plan values are takings: they stay behind the reports permission.
        '${access.reports ? ' · ${formatMoney(p.valuePaisa)}' : ''}',
  );
}

class ContactListScreen extends ConsumerWidget {
  const ContactListScreen({required this.list, super.key});

  final ContactList list;

  /// Back to the shell, then to the screen behind it.
  void _leave(BuildContext context, WidgetRef ref, VoidCallback go) {
    go();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final bool short = list.count > list.rows.length;
    return Scaffold(
      appBar: AppBar(title: Text(list.title)),
      body: SafeArea(
        child: ListView.builder(
          itemCount: list.rows.length + 2,
          itemBuilder: (BuildContext context, int i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(list.action, style: theme.textTheme.bodyMedium),
              );
            }
            if (i == list.rows.length + 1) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    if (short)
                      Text('Showing ${list.rows.length} of ${list.count}.'),
                    if (list.more != null)
                      TextButton(
                        onPressed: () =>
                            _leave(context, ref, () => list.more!(ref)),
                        child: Text(list.moreLabel!),
                      ),
                  ],
                ),
              );
            }
            final ContactRow row = list.rows[i - 1];
            final bool hasPhone = row.phone?.isNotEmpty ?? false;
            return ListTile(
              title: Text(row.name),
              subtitle: Text(row.detail),
              onTap: row.memberId != null
                  ? () => openMember(context, row.memberId!)
                  : () => _leave(
                      context,
                      ref,
                      () => openDestination(ref, row.destination!),
                    ),
              trailing: hasPhone
                  ? IconButton(
                      icon: const Icon(Icons.call_outlined),
                      tooltip: 'Call ${row.phone}',
                      onPressed: () => dialPhone(context, row.phone!),
                    )
                  : null,
            );
          },
        ),
      ),
    );
  }
}
