// The PIN resets half of the Requests destination -- the "App PIN resets"
// section of the console's `app/(app)/members/requests/page.tsx` and its
// `pin-reset-request-actions.tsx`: the desk's three answers to "I forgot my
// app PIN" -- text a new one, generate one to hand over in person (the member
// PIN sheet), or dismiss. A new PIN either way closes the request by itself.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_request.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/request_labels.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/members/member_pin_sheet.dart';
import 'package:logfitness_flutter/features/phone/member_chat.dart';
import 'package:logfitness_flutter/features/requests/renewal_request_actions.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

class PinResetRequestsTab extends ConsumerWidget {
  const PinResetRequestsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<PendingPinResetRequest>> rows = ref.watch(
      pendingPinResetRequestsProvider,
    );
    final bool autoSms = ref.watch(pinResetAutoSmsProvider).value ?? false;
    final ThemeData theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async {
        refreshMemberRequests(ref);
        try {
          await ref.read(pendingPinResetRequestsProvider.future);
        } catch (_) {
          // The list renders its own error.
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Brand.spaceMd),
        children: <Widget>[
          Text(
            autoSms
                ? 'Forgot their app PIN. Auto-send did not text these.'
                : 'Forgot their app PIN.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Brand.spaceMd),
          AsyncValueView<List<PendingPinResetRequest>>(
            skeleton: const SkeletonBlocks(
              count: 3,
              height: 96,
              padding: EdgeInsets.zero,
            ),
            value: rows,
            onRetry: () => refreshMemberRequests(ref),
            isEmpty: (List<PendingPinResetRequest> value) => value.isEmpty,
            emptyMessage: 'No PIN requests.',
            data: (List<PendingPinResetRequest> value) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final PendingPinResetRequest row in value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Brand.spaceSm),
                    child: PinResetRequestCard(row: row),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One member waiting for a PIN.
class PinResetRequestCard extends ConsumerWidget {
  const PinResetRequestCard({required this.row, super.key});

  final PendingPinResetRequest row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final PinResetRequest request = row.request;
    final PinResetRequestMember? member = row.member;
    final String name = member?.fullName ?? 'Member not readable';
    final String? phone = (member?.phone.trim().isNotEmpty ?? false)
        ? member!.phone
        : null;
    final bool busy = ref.watch(requestActionsProvider);
    // The console's `canReset` (`members.pin`). UX only.
    final bool canReset = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.managePins);
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Card(
      key: ValueKey<String>('pin-reset-request-${request.id}'),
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
                        onTap: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => MemberDetailScreen(
                                memberId: request.memberId,
                              ),
                            ),
                          );
                          if (context.mounted) refreshMemberRequests(ref);
                        },
                        child: Text(name, style: theme.textTheme.titleMedium),
                      ),
                      Text(
                        <String>[
                          if (member != null) member.memberCode,
                          member?.cardNo != null
                              ? cardLabel(member!.cardNo!)
                              : '--',
                        ].join('  '),
                        style: muted?.copyWith(fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ),
                MemberMessageButton(
                  memberId: request.memberId,
                  fullName: name,
                  phone: phone,
                ),
              ],
            ),
            const SizedBox(height: Brand.spaceSm),
            if (phone != null)
              Text(phone, style: const TextStyle(fontFeatures: _tabular))
            else
              Text('No phone', style: muted),
            const SizedBox(height: Brand.spaceXs),
            Text(
              'asked ${request.requestCount}× · last '
              '${relativeTimeLabel(request.lastRequestedAt) ?? formatDate(request.lastRequestedAt)}',
              style: muted,
            ),
            if (canReset) ...<Widget>[
              const SizedBox(height: Brand.spaceSm),
              Wrap(
                spacing: Brand.spaceSm,
                runSpacing: Brand.spaceXs,
                children: <Widget>[
                  Tooltip(
                    message: phone == null ? 'No phone on the record' : '',
                    child: FilledButton(
                      key: ValueKey<String>('pin-reset-sms-${request.id}'),
                      onPressed: phone == null || busy
                          ? null
                          : () => _sendSms(context, ref, name, phone),
                      child: const Text('Send new PIN by SMS'),
                    ),
                  ),
                  OutlinedButton.icon(
                    key: ValueKey<String>('pin-reset-desk-${request.id}'),
                    icon: const Icon(Icons.key_outlined),
                    label: const Text('Hand over at desk'),
                    onPressed: () async {
                      await showMemberPinSheet(
                        context,
                        memberId: request.memberId,
                        fullName: name,
                        phone: phone ?? '',
                      );
                      if (context.mounted) refreshMemberRequests(ref);
                    },
                  ),
                  TextButton(
                    key: ValueKey<String>('pin-reset-dismiss-${request.id}'),
                    onPressed: busy
                        ? null
                        : () async {
                            final RequestActionOutcome outcome = await ref
                                .read(requestActionsProvider.notifier)
                                .dismissPinReset(request.id);
                            if (context.mounted) {
                              showRequestOutcome(context, outcome);
                            }
                          },
                    child: Text(busy ? 'Saving...' : 'Dismiss'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _sendSms(
    BuildContext context,
    WidgetRef ref,
    String name,
    String phone,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? message = await showDialog<String>(
      context: context,
      builder: (_) => _SendPinSmsDialog(
        memberId: row.request.memberId,
        fullName: name,
        phone: phone,
      ),
    );
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

/// "Send {name} a new PIN?" -- stays open until the RPC answers, so a refusal
/// ("This member has no mobile number to text…", "SMS is not set up for this
/// gym…") shows here, as the console's dialog does.
class _SendPinSmsDialog extends ConsumerStatefulWidget {
  const _SendPinSmsDialog({
    required this.memberId,
    required this.fullName,
    required this.phone,
  });

  final String memberId;
  final String fullName;
  final String phone;

  @override
  ConsumerState<_SendPinSmsDialog> createState() => _SendPinSmsDialogState();
}

class _SendPinSmsDialogState extends ConsumerState<_SendPinSmsDialog> {
  String? _error;

  Future<void> _send() async {
    setState(() => _error = null);
    final RequestActionOutcome outcome = await ref
        .read(requestActionsProvider.notifier)
        .sendPinSms(widget.memberId);
    if (!mounted) return;
    switch (outcome) {
      case RequestActionSucceeded(:final String message):
        Navigator.of(context).pop(message);
      case RequestActionFailed(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool busy = ref.watch(requestActionsProvider);
    // Held open while the RPC runs, so neither the barrier nor Back can drop
    // its answer.
    return PopScope(canPop: !busy, child: _dialog(context, busy));
  }

  Widget _dialog(BuildContext context, bool busy) {
    return AlertDialog(
      title: Text('Send ${widget.fullName} a new PIN?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (_error != null) ...<Widget>[
            Text(
              _error!,
              key: const ValueKey<String>('pin-reset-sms-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: Brand.spaceSm),
          ],
          Text(
            'Text a new PIN to ${widget.phone}? Their old PIN stops working.',
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey<String>('pin-reset-sms-confirm'),
          onPressed: busy ? null : _send,
          child: Text(busy ? 'Sending...' : 'Send new PIN'),
        ),
      ],
    );
  }
}
