// "Reset password" / "Activate" for a colleague: the console's
// `components/staff/reset-password-dialog.tsx` as a bottom sheet, same copy.
// The write is the `staff-password-reset` Edge Function (see
// `StaffRepository.resetStaffPassword`).
//
// The password lives in this sheet's two text controllers and nowhere else.
// They are disposed with the sheet, the controller only passes the value
// through, and the success sentence is the server's, which never contains it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// Opens the sheet. Resolves to the success sentence, `null` when dismissed.
Future<String?> showResetPasswordSheet(
  BuildContext context, {
  required StaffMember staff,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ResetPasswordSheet(staff: staff),
  );
}

class ResetPasswordSheet extends ConsumerStatefulWidget {
  const ResetPasswordSheet({required this.staff, super.key});

  final StaffMember staff;

  @override
  ConsumerState<ResetPasswordSheet> createState() => _ResetPasswordSheetState();
}

class _ResetPasswordSheetState extends ConsumerState<ResetPasswordSheet> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  Map<String, String> _fieldErrors = const <String, String>{};
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _invited => widget.staff.status == StaffStatus.invited;

  Future<void> _submit() async {
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .resetStaffPassword(
          staffId: widget.staff.id,
          targetRole: widget.staff.role,
          password: _password.text,
          confirm: _confirm.text,
        );
    if (!mounted) return;
    switch (outcome) {
      case StaffAdminSucceeded(:final String message):
        Navigator.of(context).pop(message);
      case StaffAdminFailed(:final failure, :final fieldErrors):
        setState(() {
          _fieldErrors = fieldErrors;
          _error = fieldErrors.isEmpty ? failure.message : null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final bool busy = ref.watch(staffAdminProvider);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          0,
          Brand.spaceMd,
          Brand.spaceMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '${_invited ? 'Activate' : 'Reset password for'} '
              '${widget.staff.fullName}',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: Brand.spaceXs),
            Text(
              _invited
                  ? 'They have not signed up yet. This creates their account '
                        'now with the password you choose and marks them '
                        'Active, so nobody has to wait for an email.'
                  : 'Use this when they have forgotten it. They can change it '
                        'again themselves from the sign-in page.',
              style: muted,
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: Brand.spaceSm),
              Text(
                _error!,
                key: const ValueKey<String>('reset-password-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: Brand.spaceMd),
            TextField(
              key: const ValueKey<String>('reset-password-new'),
              controller: _password,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const <String>[AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: 'New password',
                errorText: _fieldErrors[StaffField.password],
              ),
            ),
            const SizedBox(height: Brand.spaceSm),
            TextField(
              key: const ValueKey<String>('reset-password-confirm'),
              controller: _confirm,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const <String>[AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: 'Confirm password',
                errorText: _fieldErrors[StaffField.confirm],
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            Text(
              _invited
                  ? 'Share this password with them directly. They can sign in '
                        'with it straight away, no email needed.'
                  : 'Share the new password with them directly. Their old one '
                        'stops working immediately.',
              style: muted,
            ),
            const SizedBox(height: Brand.spaceMd),
            FilledButton(
              key: const ValueKey<String>('reset-password-submit'),
              onPressed: busy ? null : _submit,
              child: Text(
                busy
                    ? 'Saving...'
                    : _invited
                    ? 'Activate'
                    : 'Set password',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
