// The member's renewal requests on their profile -- the console's
// `components/members/member-renewal-requests.tsx`. A pending one is a banner
// with Mark done / Reject (the real answer is Renew, which closes it by
// itself); with nothing pending, past asks fold into one line; with no
// history at all, nothing.
//
// **Mounting contract:** a [Column], not a scrollable; place it inside
// something that scrolls.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/request_labels.dart';
import 'package:logfitness_flutter/features/requests/renewal_request_actions.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

String _statusLabel(RenewalRequestStatus status) => switch (status) {
  RenewalRequestStatus.pending => 'Pending',
  RenewalRequestStatus.done => 'Done',
  RenewalRequestStatus.rejected => 'Rejected',
};

class MemberRenewalRequestsPanel extends ConsumerWidget {
  const MemberRenewalRequestsPanel({
    required this.memberId,
    required this.fullName,
    super.key,
  });

  final String memberId;
  final String fullName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // UX only: `handle_renewal_request` refuses a trainer by itself, and
    // anyone whose role lacks `members.edit`.
    final bool canManage = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.editMembers);
    // A failed read renders nothing rather than taking the Actions tab down
    // with it; the Requests destination is where a failure is worth showing.
    final List<RenewalRequest> requests =
        ref.watch(memberRenewalRequestsProvider(memberId)).value ??
        const <RenewalRequest>[];
    if (requests.isEmpty) return const SizedBox.shrink();

    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final RenewalRequest? pending = requests
        .where((RenewalRequest r) => r.status == RenewalRequestStatus.pending)
        .firstOrNull;
    final List<RenewalRequest> past = requests
        .where((RenewalRequest r) => r.status != RenewalRequestStatus.pending)
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.only(bottom: Brand.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (pending != null)
            Container(
              key: const ValueKey<String>('member-renewal-request-pending'),
              padding: const EdgeInsets.all(Brand.spaceMd),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(Brand.radiusMedium),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Asked to renew from the balance page',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: Brand.spaceXs),
                  Text(
                    <String>[
                      relativeTimeLabel(pending.lastRequestedAt) ??
                          formatDateTime(pending.lastRequestedAt),
                      'asked ${pending.requestCount}×',
                      'phone ${pending.phone ?? '—'}',
                      if (pending.note != null) 'note ${pending.note}',
                    ].join(' · '),
                    style: muted,
                  ),
                  if (canManage) ...<Widget>[
                    const SizedBox(height: Brand.spaceSm),
                    RenewalRequestActions(
                      requestId: pending.id,
                      memberId: memberId,
                      fullName: fullName,
                    ),
                  ],
                ],
              ),
            ),
          if (past.isNotEmpty)
            ExpansionTile(
              key: const ValueKey<String>('member-renewal-requests-past'),
              tilePadding: EdgeInsets.zero,
              title: Text('Past requests (${past.length})', style: muted),
              children: <Widget>[
                for (final RenewalRequest row in past)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: Brand.spaceXs),
                      child: Text(
                        <String>[
                          formatDateTime(row.lastRequestedAt),
                          _statusLabel(row.status),
                          if (row.handledNote != null) row.handledNote!,
                          if (row.requestCount > 1)
                            'asked ${row.requestCount}×',
                        ].join(' · '),
                        style: muted,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
