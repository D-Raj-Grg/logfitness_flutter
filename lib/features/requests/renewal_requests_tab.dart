// The renewals half of the Requests destination -- the "Renewals" section of
// the console's `app/(app)/members/requests/page.tsx`, one card per row of its
// table: who, which phone, their note, how often and how lately they asked,
// the plan it would extend, and the desk's three answers (Renew, Mark done,
// Reject).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/request_labels.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/payments/renew_membership_screen.dart';
import 'package:logfitness_flutter/features/phone/member_chat.dart';
import 'package:logfitness_flutter/features/requests/renewal_request_actions.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

class RenewalRequestsTab extends ConsumerWidget {
  const RenewalRequestsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<PendingRenewalRequest>> rows = ref.watch(
      pendingRenewalRequestsProvider,
    );
    final ThemeData theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async {
        refreshMemberRequests(ref);
        try {
          await ref.read(pendingRenewalRequestsProvider.future);
        } catch (_) {
          // The list renders its own error.
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Brand.spaceMd),
        children: <Widget>[
          Text(
            'Asked to renew from the balance page.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Brand.spaceMd),
          AsyncValueView<List<PendingRenewalRequest>>(
            skeleton: const SkeletonBlocks(
              count: 3,
              height: 96,
              padding: EdgeInsets.zero,
            ),
            value: rows,
            onRetry: () => refreshMemberRequests(ref),
            isEmpty: (List<PendingRenewalRequest> value) => value.isEmpty,
            emptyMessage:
                'No one is waiting.\n'
                'New requests from the balance page show up here.',
            data: (List<PendingRenewalRequest> value) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final PendingRenewalRequest row in value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Brand.spaceSm),
                    child: RenewalRequestCard(row: row),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One waiting member.
class RenewalRequestCard extends ConsumerWidget {
  const RenewalRequestCard({required this.row, super.key});

  final PendingRenewalRequest row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final RenewalRequest request = row.request;
    final RenewalRequestMember? member = row.member;
    final String name = member?.fullName ?? 'Member not readable';
    final String? expiry = expiryLabel(member?.daysToExpiry);
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    // The console's `canRenew` (`payments.collect`) and `canHandle`
    // (`members.edit`). UX only; the RPCs refuse independently.
    final Set<StaffCapability> capabilities = ref.watch(
      staffCapabilitiesProvider,
    );
    final bool canRenew = capabilities.contains(
      StaffCapability.renewMembership,
    );
    final bool canHandle = capabilities.contains(StaffCapability.editMembers);

    return Card(
      key: ValueKey<String>('renewal-request-${request.id}'),
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Brand.radiusMedium),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      InkWell(
                        onTap: () => _open(
                          context,
                          ref,
                          MemberDetailScreen(memberId: request.memberId),
                        ),
                        child: Text(name, style: theme.textTheme.titleMedium),
                      ),
                      if (member != null)
                        Text(
                          <String>[
                            member.memberCode,
                            if (member.cardNo != null)
                              cardLabel(member.cardNo!),
                          ].join('  '),
                          style: muted?.copyWith(fontFamily: 'monospace'),
                        ),
                    ],
                  ),
                ),
                MemberMessageButton(
                  memberId: request.memberId,
                  fullName: name,
                  phone: member?.phone,
                ),
              ],
            ),
            const SizedBox(height: Brand.spaceSm),
            if (member != null)
              Text(
                member.phone,
                style: const TextStyle(fontFeatures: _tabular),
              ),
            if (showTypedPhone(typed: request.phone, onRecord: member?.phone))
              Text('Typed on the page: ${request.phone}', style: muted),
            if (request.note != null) ...<Widget>[
              const SizedBox(height: Brand.spaceXs),
              Text(request.note!),
            ],
            const SizedBox(height: Brand.spaceXs),
            Text(
              'asked ${request.requestCount}× · last '
              '${relativeTimeLabel(request.lastRequestedAt) ?? formatDate(request.lastRequestedAt)}',
              style: muted,
            ),
            const SizedBox(height: Brand.spaceXs),
            if (member?.currentPlanName != null)
              Text.rich(
                TextSpan(
                  text: member!.currentPlanName,
                  children: <InlineSpan>[
                    if (expiry != null)
                      TextSpan(
                        text: ' · $expiry',
                        style: TextStyle(
                          color: (member.daysToExpiry ?? 0) < 0
                              ? scheme.error
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              )
            else
              Text('No plan', style: muted),
            const SizedBox(height: Brand.spaceSm),
            Wrap(
              spacing: Brand.spaceSm,
              runSpacing: Brand.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                if (canRenew)
                  FilledButton(
                    key: ValueKey<String>('renewal-renew-${request.id}'),
                    onPressed: () => _open(
                      context,
                      ref,
                      RenewMembershipScreen(
                        memberId: request.memberId,
                        memberName: member?.fullName,
                      ),
                    ),
                    child: const Text('Renew'),
                  ),
                if (canHandle)
                  RenewalRequestActions(
                    requestId: request.id,
                    memberId: request.memberId,
                    fullName: name,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Opens [screen] and re-reads the list on the way back: a renewal sold
  /// there closed this request in the database (a trigger on `memberships`).
  Future<void> _open(BuildContext context, WidgetRef ref, Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute<void>(builder: (_) => screen));
    if (context.mounted) refreshMemberRequests(ref);
  }
}
