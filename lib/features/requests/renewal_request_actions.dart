// "Mark done" and "Reject", the two ways to close a renewal request without
// renewing -- the console's `components/members/renewal-request-actions.tsx`.
// Renewing the member at the desk closes the request by itself, so these only
// cover a request settled some other way.
//
// Shared by the Requests list and the member profile's request banner, so the
// two cannot word the same answer differently.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/reason_dialog.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';

/// The two buttons, side by side.
class RenewalRequestActions extends ConsumerWidget {
  const RenewalRequestActions({
    required this.requestId,
    required this.memberId,
    required this.fullName,
    super.key,
  });

  final String requestId;
  final String memberId;
  final String fullName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool busy = ref.watch(requestActionsProvider);
    return Wrap(
      spacing: Brand.spaceSm,
      runSpacing: Brand.spaceXs,
      children: <Widget>[
        OutlinedButton(
          key: ValueKey<String>('renewal-mark-done-$requestId'),
          onPressed: busy ? null : () => _markDone(context, ref),
          child: Text(busy ? 'Saving...' : 'Mark done'),
        ),
        TextButton(
          key: ValueKey<String>('renewal-reject-$requestId'),
          onPressed: busy ? null : () => _reject(context, ref),
          child: const Text('Reject'),
        ),
      ],
    );
  }

  Future<void> _markDone(BuildContext context, WidgetRef ref) async {
    final RequestActionOutcome outcome = await ref
        .read(requestActionsProvider.notifier)
        .markRenewalDone(requestId: requestId, memberId: memberId);
    if (!context.mounted) return;
    _show(context, outcome);
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final String? note = await showReasonDialog(
      context,
      title: "Reject $fullName's request?",
      body:
          'The request leaves the waiting list. Nothing is sent to the '
          'member; the note is for the desk.',
      // The dialog appends " (optional)": the console's "Note (optional)".
      fieldLabel: 'Note',
      hint: 'Could not reach them',
      confirmLabel: 'Reject request',
      destructive: true,
      required: false,
    );
    // Null is "backed out"; an empty string is "rejected with no note".
    if (note == null || !context.mounted) return;
    final RequestActionOutcome outcome = await ref
        .read(requestActionsProvider.notifier)
        .rejectRenewal(requestId: requestId, memberId: memberId, note: note);
    if (!context.mounted) return;
    _show(context, outcome);
  }
}

/// The console's toast on success; the database's own sentence on failure.
void showRequestOutcome(BuildContext context, RequestActionOutcome outcome) =>
    _show(context, outcome);

void _show(BuildContext context, RequestActionOutcome outcome) {
  switch (outcome) {
    case RequestActionSucceeded(:final String message):
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    case RequestActionFailed(:final failure):
      showFailureSnackBar(context, failure);
  }
}
