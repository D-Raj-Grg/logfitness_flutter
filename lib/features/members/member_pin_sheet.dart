// Every PIN flow for one member in one bottom sheet -- the console's
// `components/members/member-pin-controls.tsx`: generate (shown once, with
// Copy), text a new PIN to the phone on the record (never shown here), set a
// custom PIN, remove. Plus [MemberPinTile], the profile row that opens it.
//
// The generated PIN lives in `memberPinSheetProvider`, which only this sheet
// watches and which disposes when the sheet closes -- see
// `member_pin_controller.dart`. The reveal cannot be dismissed by a stray tap
// on the barrier, a back gesture or a drag (the sheet is not draggable at
// all; the console's `disablePointerDismissal`): only Done closes it, so a
// PIN shown once is not lost by accident.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/member_pin.dart';
import 'package:logfitness_flutter/features/members/member_pin_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// Opens the PIN sheet for one member.
///
/// [phone] is the phone on the member's record: empty means "Send new PIN by
/// SMS" is off with a hint; null (a caller that does not know it) leaves the
/// button on and the database says if there is no mobile.
Future<void> showMemberPinSheet(
  BuildContext context, {
  required String memberId,
  required String fullName,
  String? phone,
}) async {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  final String? message = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does
    // not see, so a swipe would close the reveal and lose a PIN the database
    // has already set. Every view has its own Cancel or Done.
    showDragHandle: false,
    enableDrag: false,
    builder: (_) => MemberPinSheetView(
      memberId: memberId,
      fullName: fullName,
      phone: phone,
    ),
  );
  if (message != null && message.isNotEmpty) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class MemberPinSheetView extends ConsumerStatefulWidget {
  const MemberPinSheetView({
    required this.memberId,
    required this.fullName,
    this.phone,
    super.key,
  });

  final String memberId;
  final String fullName;
  final String? phone;

  @override
  ConsumerState<MemberPinSheetView> createState() => _MemberPinSheetViewState();
}

class _MemberPinSheetViewState extends ConsumerState<MemberPinSheetView> {
  final TextEditingController _custom = TextEditingController();
  late final AppLifecycleListener _lifecycle;
  bool _copied = false;

  MemberPinSheet get _controller =>
      ref.read(memberPinSheetProvider(widget.memberId).notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (AppLifecycleState state) {
        // Backgrounded: the PIN goes now, not when the sheet closes. Not on
        // `inactive`, which is also a pulled-down notification shade while
        // the desk is reading the PIN out.
        if (!mounted) return;
        if (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused) {
          _controller.forgetPin();
          _copied = false;
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _custom.dispose();
    super.dispose();
  }

  bool get _noPhone => widget.phone != null && widget.phone!.trim().isEmpty;

  void _close([String? message]) => Navigator.of(context).pop(message);

  Future<void> _settle(Future<MemberPinOutcome> pending) async {
    final MemberPinOutcome outcome = await pending;
    if (!mounted) return;
    if (outcome case MemberPinClosed(:final String message)) _close(message);
  }

  Future<void> _copy(String pin) async {
    try {
      await Clipboard.setData(ClipboardData(text: pin));
      if (mounted) setState(() => _copied = true);
    } catch (_) {
      // No clipboard: the PIN is still on screen to read out.
    }
  }

  @override
  Widget build(BuildContext context) {
    final MemberPinSheetState sheet = ref.watch(
      memberPinSheetProvider(widget.memberId),
    );
    final AsyncValue<MemberPinStatus> status = ref.watch(
      memberPinStatusProvider(widget.memberId),
    );

    final Widget body = switch (sheet.view) {
      MemberPinView.reveal => _reveal(context, sheet),
      MemberPinView.custom => _customForm(context, sheet),
      MemberPinView.sms => _confirm(
        context,
        sheet,
        title: 'Send ${widget.fullName} a new PIN?',
        body:
            'Text a new PIN to '
            '${(widget.phone?.trim().isNotEmpty ?? false) ? widget.phone : 'the phone on their record'}'
            '? Their old PIN stops working.',
        action: sheet.busy ? 'Sending...' : 'Send new PIN',
        destructive: false,
        onConfirm: () => _settle(_controller.sendSms()),
      ),
      MemberPinView.remove => _confirm(
        context,
        sheet,
        title: "Remove ${widget.fullName}'s PIN?",
        body:
            'They will not be able to sign in to the app until a new PIN is '
            'set.',
        action: sheet.busy ? 'Removing...' : 'Remove PIN',
        destructive: true,
        onConfirm: () => _settle(_controller.remove()),
      ),
      MemberPinView.menu => _menu(context, sheet, status),
    };

    return PopScope(
      // A PIN on screen closes only through Done.
      // Nor while an action is in flight: a Generate that lands after the
      // sheet closed would replace the PIN with one nobody saw.
      canPop: sheet.view != MemberPinView.reveal && !sheet.busy,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Brand.spaceLg,
          0,
          Brand.spaceLg,
          Brand.spaceLg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(child: body),
      ),
    );
  }

  Widget _error(BuildContext context, MemberPinSheetState sheet) {
    final String? error = sheet.error;
    if (error == null) return const SizedBox.shrink();
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Brand.spaceMd),
      child: Text(
        error,
        key: const ValueKey<String>('member-pin-error'),
        style: TextStyle(color: scheme.error),
      ),
    );
  }

  Widget _title(BuildContext context, String title, String description) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Brand.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: Brand.spaceXs),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu(
    BuildContext context,
    MemberPinSheetState sheet,
    AsyncValue<MemberPinStatus> status,
  ) {
    final MemberPinStatus? shown = status.hasError ? null : status.value;
    final bool hasPin = shown?.hasPin ?? false;
    final String label = status.isLoading && !status.hasValue
        ? 'Reading…'
        : pinStatusLabel(shown);
    final ThemeData theme = Theme.of(context);

    final VoidCallback? generate = sheet.busy
        ? null
        : () => _settle(_controller.generate());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _title(context, 'Member app PIN', '${widget.fullName} · $label'),
        _error(context, sheet),
        // Only one primary: with no PIN yet, generating is the next step;
        // once there is one, regenerating is the exception and steps back.
        if (hasPin)
          OutlinedButton(
            key: const ValueKey<String>('member-pin-generate'),
            onPressed: generate,
            child: Text(sheet.busy ? 'Working...' : 'Generate new PIN'),
          )
        else
          FilledButton(
            key: const ValueKey<String>('member-pin-generate'),
            onPressed: generate,
            child: Text(sheet.busy ? 'Working...' : 'Generate new PIN'),
          ),
        const SizedBox(height: Brand.spaceSm),
        Tooltip(
          message: _noPhone ? kMemberPinNoPhoneHint : '',
          child: OutlinedButton.icon(
            key: const ValueKey<String>('member-pin-sms'),
            icon: const Icon(Icons.sms_outlined),
            label: const Text('Send new PIN by SMS'),
            onPressed: sheet.busy || _noPhone
                ? null
                : () => _controller.show(MemberPinView.sms),
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        OutlinedButton(
          key: const ValueKey<String>('member-pin-custom'),
          onPressed: sheet.busy
              ? null
              : () {
                  _custom.clear();
                  _controller.show(MemberPinView.custom);
                },
          child: const Text('Set custom PIN'),
        ),
        if (hasPin) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          TextButton(
            key: const ValueKey<String>('member-pin-remove'),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: sheet.busy
                ? null
                : () => _controller.show(MemberPinView.remove),
            child: const Text('Remove PIN'),
          ),
        ],
        const SizedBox(height: Brand.spaceMd),
        Text(
          _noPhone
              ? '$kMemberPinHelper $kMemberPinNoPhoneHint'
              : kMemberPinHelper,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _reveal(BuildContext context, MemberPinSheetState sheet) {
    final ThemeData theme = Theme.of(context);
    final String pin = sheet.pin ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _title(
          context,
          'New PIN for ${widget.fullName}',
          'Tell the member this PIN now. It will not be shown again.',
        ),
        Container(
          padding: const EdgeInsets.symmetric(vertical: Brand.spaceMd),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(Brand.radiusMedium),
          ),
          child: Text(
            pin,
            key: const ValueKey<String>('member-pin-generated'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontFamily: 'monospace',
              letterSpacing: 8,
            ),
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        OutlinedButton.icon(
          key: const ValueKey<String>('member-pin-copy'),
          icon: Icon(_copied ? Icons.check : Icons.copy),
          label: Text(_copied ? 'Copied' : 'Copy PIN'),
          onPressed: pin.isEmpty ? null : () => _copy(pin),
        ),
        const SizedBox(height: Brand.spaceMd),
        Container(
          padding: const EdgeInsets.all(Brand.spaceSm),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.1),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(Brand.radiusMedium),
          ),
          child: const Text(
            'Once you close this, the PIN cannot be read back. If it is lost, '
            'generate a new one.',
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        Text(kMemberPinHelper, style: theme.textTheme.bodySmall),
        const SizedBox(height: Brand.spaceMd),
        FilledButton(
          key: const ValueKey<String>('member-pin-done'),
          onPressed: () => _close(),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _customForm(BuildContext context, MemberPinSheetState sheet) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _custom,
      builder: (BuildContext context, TextEditingValue value, _) {
        final bool valid = kCustomPinPattern.hasMatch(value.text);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _title(
              context,
              'Set a PIN for ${widget.fullName}',
              'Exactly 6 digits. It replaces any PIN they have now and clears '
                  'a lock.',
            ),
            _error(context, sheet),
            TextField(
              key: const ValueKey<String>('member-pin-custom-field'),
              controller: _custom,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              // Not remembered, suggested or offered to autofill.
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const <String>[],
              decoration: const InputDecoration(
                labelText: 'PIN',
                hintText: '6 digits',
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontFamily: 'monospace', letterSpacing: 4),
            ),
            const SizedBox(height: Brand.spaceMd),
            _buttons(
              confirm: sheet.busy ? 'Saving...' : 'Set PIN',
              destructive: false,
              onConfirm: sheet.busy || !valid
                  ? null
                  : () => _settle(_controller.setCustom(value.text)),
              busy: sheet.busy,
            ),
          ],
        );
      },
    );
  }

  Widget _confirm(
    BuildContext context,
    MemberPinSheetState sheet, {
    required String title,
    required String body,
    required String action,
    required bool destructive,
    required VoidCallback onConfirm,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _title(context, title, body),
        _error(context, sheet),
        _buttons(
          confirm: action,
          destructive: destructive,
          onConfirm: sheet.busy ? null : onConfirm,
          busy: sheet.busy,
        ),
      ],
    );
  }

  Widget _buttons({
    required String confirm,
    required bool destructive,
    required VoidCallback? onConfirm,
    required bool busy,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        TextButton(
          onPressed: busy ? null : () => _close(),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: Brand.spaceSm),
        FilledButton(
          key: const ValueKey<String>('member-pin-confirm'),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          onPressed: onConfirm,
          child: Text(confirm),
        ),
      ],
    );
  }
}

/// The "Member app PIN" row on the member profile: the status, and a tap
/// that opens [showMemberPinSheet]. Nothing for a role without
/// [StaffCapability.managePins] -- a trainer never sees a PIN control.
class MemberPinTile extends ConsumerWidget {
  const MemberPinTile({
    required this.memberId,
    required this.fullName,
    this.phone,
    super.key,
  });

  final String memberId;
  final String fullName;
  final String? phone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // UX only: `member_pin_authorize` refuses a trainer by itself.
    if (!ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.managePins)) {
      return const SizedBox.shrink();
    }
    final AsyncValue<MemberPinStatus> status = ref.watch(
      memberPinStatusProvider(memberId),
    );
    final bool noPhone = phone != null && phone!.trim().isEmpty;
    final String label = status.isLoading && !status.hasValue
        ? 'Reading…'
        : pinStatusLabel(status.hasError ? null : status.value);

    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Widget tile = ListTile(
      key: const ValueKey<String>('member-pin-tile'),
      leading: const Icon(Icons.key_outlined),
      title: const Text('Member app PIN'),
      subtitle: Text(
        '$label\n'
        '${noPhone ? '$kMemberPinHelper $kMemberPinNoPhoneHint' : kMemberPinHelper}',
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => showMemberPinSheet(
        context,
        memberId: memberId,
        fullName: fullName,
        phone: phone,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Brand.spaceMd),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Brand.radiusMedium),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: tile,
      ),
    );
  }
}
