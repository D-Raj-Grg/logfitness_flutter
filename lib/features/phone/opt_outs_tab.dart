// The numbers that get no offers.
//
// Mirrors `OptOutsCard` in `components/phone/phone-settings.tsx`, and nothing
// else on the console's Settings tab: call forwarding and delivery reports
// queue commands to the SIM modem and stay on the console.
//
// Everyone who can open Phone reads the list; only the owner changes it
// (`managePhoneOptOuts`, UX only -- `phone_set_opt_out` raises 42501 for anyone
// else and `phoneFailure` keeps the sentence as written). Reminders and receipts still go
// to an opted-out number; only announcements and offers stop.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/phone/phone_actions_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_inbox_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

const Key optOutNumberKey = ValueKey<String>('phone-optout-number');
const Key optOutAddKey = ValueKey<String>('phone-optout-add');
Key optOutRemoveKey(String msisdn) =>
    ValueKey<String>('phone-optout-remove-$msisdn');

/// The sentence a manager reads above the list.
const String kOptOutsOwnersNote =
    "These settings are the owner's. You can see them here but not change "
    'them.';

class OptOutsTab extends ConsumerStatefulWidget {
  const OptOutsTab({super.key});

  @override
  ConsumerState<OptOutsTab> createState() => _OptOutsTabState();
}

class _OptOutsTabState extends ConsumerState<OptOutsTab> {
  final TextEditingController _number = TextEditingController();
  String? _numberError;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final failure = await ref.read(phoneOptOutsProvider.notifier).refresh();
    if (failure != null && mounted) showFailureSnackBar(context, failure);
  }

  Future<void> _add() async {
    final PhoneActionResult result = await ref
        .read(phoneActionsProvider.notifier)
        .addOptOut(_number.text);
    if (!mounted) return;
    _report(result);
    if (result is PhoneActionSucceeded) _number.clear();
    setState(
      () => _numberError = result is PhoneActionInvalid ? result.message : null,
    );
  }

  Future<void> _remove(String msisdn) async {
    _report(await ref.read(phoneActionsProvider.notifier).removeOptOut(msisdn));
  }

  void _report(PhoneActionResult result) {
    if (!mounted) return;
    switch (result) {
      case PhoneActionSucceeded(:final String message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case PhoneActionInvalid():
        break; // shown under the field
      case PhoneActionFailed(:final failure):
        showFailureSnackBar(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isOwner = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.managePhoneOptOuts);
    final bool busy = ref.watch(phoneActionsProvider);
    final AsyncValue<List<SmsOptOut>> rows = ref.watch(phoneOptOutsProvider);

    return AsyncValueView<List<SmsOptOut>>(
      skeleton: const SkeletonRows(),
      value: rows,
      onRetry: () => ref.invalidate(phoneOptOutsProvider),
      data: (List<SmsOptOut> list) => RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(Brand.spaceMd),
          children: <Widget>[
            if (!isOwner) ...<Widget>[
              Text(
                kOptOutsOwnersNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),
            ],
            Text('Opted out of offers', style: theme.textTheme.titleMedium),
            const SizedBox(height: Brand.spaceXs),
            Text(
              'A member who texts STOP, UNSUBSCRIBE, BAND or बन्द to the gym '
              'SIM gets no more announcements; START brings them back. '
              'Reminders and receipts still go.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            if (isOwner)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: optOutNumberKey,
                      controller: _number,
                      enabled: !busy,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) {
                        if (_numberError != null) {
                          setState(() => _numberError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Add a number',
                        hintText: '98XXXXXXXX',
                        errorText: _numberError,
                      ),
                    ),
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: OutlinedButton(
                      key: optOutAddKey,
                      onPressed: busy ? null : _add,
                      child: Text(busy ? 'Adding…' : 'Stop offers'),
                    ),
                  ),
                ],
              )
            else
              Text(
                'Only the owner can change this.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: Brand.spaceMd),
            if (list.isEmpty)
              Container(
                padding: const EdgeInsets.all(Brand.spaceLg),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(Brand.radiusMedium),
                ),
                child: Text(
                  'Nobody has opted out.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final SmsOptOut row in list)
                _OptOutRow(
                  row: row,
                  // Only the owner has the button; while a write is running it
                  // stays, greyed, so the rows do not change height.
                  onRemove: isOwner ? () => _remove(row.msisdn) : null,
                  enabled: !busy,
                ),
          ],
        ),
      ),
    );
  }
}

class _OptOutRow extends StatelessWidget {
  const _OptOutRow({
    required this.row,
    required this.onRemove,
    required this.enabled,
  });

  final SmsOptOut row;

  /// False while a write is running.
  final bool enabled;

  /// Null for a reader who may not change the list.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(formatMsisdn(row.msisdn), style: theme.textTheme.titleSmall),
      subtitle: Text(
        '${row.textedStop ? 'Texted STOP' : 'Added by staff'} · '
        '${formatDateTime(row.createdAt)}',
      ),
      trailing: onRemove == null
          ? null
          : TextButton(
              key: optOutRemoveKey(row.msisdn),
              onPressed: enabled ? onRemove : null,
              child: Semantics(
                label:
                    'Remove ${formatMsisdn(row.msisdn)} from the opt-out list',
                excludeSemantics: true,
                child: const Text('Remove'),
              ),
            ),
    );
  }
}
