// Write to a number, or to a member found by typing their name.
//
// Mirrors `components/phone/new-message-dialog.tsx`: one box for the recipient
// that takes either a number or part of a name, a list of members that appears
// when it holds letters, and the message with its length. On a phone it is a
// bottom sheet, for the reason `member_message_sheet.dart` gives: a dialog
// leaves ~200 logical pixels once the keyboard is up and Send ends up behind it.
//
// Sends through `phone_send`, which queues the message -- "Queued. It goes out
// within a minute." is the whole truth, and "Sent" is not. On success the sheet
// closes and hands back the number the database normalised, so the screen under
// it can open that thread.
//
// The console's description line says the message "goes out from the gym SIM,
// or the gateway if the SIM is offline". That stopped being true on 2026-12-10
// (`20261210010000_sms_single_route.sql`: one route per gym, no fallback), so
// this says only what is true under every route -- queued first, then sent --
// and promises no time: a SIM-route message waits for the SIM.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/validation/phone_send.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/phone/phone_actions_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_recipients_controller.dart';
import 'package:logfitness_flutter/features/phone/widgets/sms_counter.dart';

const Key newMessageToKey = ValueKey<String>('phone-new-to');
const Key newMessageBodyKey = ValueKey<String>('phone-new-body');
const Key newMessageSendKey = ValueKey<String>('phone-new-send');

/// Opens the sheet. Returns the number a message was sent to, or null.
Future<String?> showNewMessageSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does not
    // see, so a swipe mid-save would lose the result.
    showDragHandle: false,
    enableDrag: false,
    builder: (BuildContext _) => const NewMessageSheet(),
  );
}

class NewMessageSheet extends ConsumerStatefulWidget {
  const NewMessageSheet({super.key});

  @override
  ConsumerState<NewMessageSheet> createState() => _NewMessageSheetState();
}

class _NewMessageSheetState extends ConsumerState<NewMessageSheet> {
  final TextEditingController _to = TextEditingController();
  final TextEditingController _body = TextEditingController();
  final SearchDebounce _debounce = SearchDebounce();

  /// What the members are being searched for; empty for nothing.
  String _term = '';

  /// What the box now asks for. Ahead of [_term] while typing.
  String _wanted = '';
  MemberOverview? _picked;
  String? _toError;
  String? _bodyError;

  /// Why the last send did not land. On the sheet, not in a snackbar: that
  /// would sit behind it.
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    _body.addListener(_onBodyChanged);
  }

  @override
  void dispose() {
    _debounce.cancel();
    _to.dispose();
    _body
      ..removeListener(_onBodyChanged)
      ..dispose();
    super.dispose();
  }

  void _onBodyChanged() {
    if (mounted) setState(() => _bodyError = null);
  }

  void _onToChanged(String value) {
    _debounce.cancel();
    final String term = value.trim();
    // A number is used as typed; only letters make it a name to look for.
    final bool name = term.length >= 2 && !looksLikeNumber(term);
    setState(() {
      _picked = null;
      _toError = null;
      _wanted = name ? term : '';
      if (!name) _term = '';
    });
    if (!name || term == _term) return;
    _debounce.run(term, (String next) {
      if (mounted) setState(() => _term = next);
    });
  }

  void _pick(MemberOverview member) {
    _debounce.cancel();
    setState(() {
      _picked = member;
      _term = '';
      _wanted = '';
      _toError = null;
      _to.text = '${member.fullName} (${member.phone})';
    });
  }

  Future<void> _send() async {
    setState(() => _failure = null);
    final PhoneActionResult result = await ref
        .read(phoneActionsProvider.notifier)
        .sendNew(to: _picked?.phone ?? _to.text, body: _body.text);
    if (!mounted) return;

    switch (result) {
      case PhoneActionSucceeded(:final String message, :final String? to):
        // The messenger is read before the pop, because after it this
        // context's Scaffold is gone.
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop(to);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case PhoneActionInvalid(:final String? toError, :final String? bodyError):
        setState(() {
          _toError = toError;
          _bodyError = bodyError;
        });
      case PhoneActionFailed(:final failure):
        // Verbatim, and the sheet stays open with what was typed.
        setState(() => _failure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool sending = ref.watch(phoneActionsProvider);
    final String body = _body.text;
    final bool tooLong = body.runes.length > kPhoneMaxChars;
    final bool canSend =
        !sending &&
        !tooLong &&
        body.trim().isNotEmpty &&
        (_picked != null || _to.text.trim().isNotEmpty);

    // Watched while the box moves on, so typing back to it asks nothing.
    final AsyncValue<List<MemberOverview>>? search = _term.isEmpty
        ? null
        : ref.watch(phoneRecipientSearchProvider(_term));
    final bool searching =
        _wanted.isNotEmpty &&
        (_wanted != _term || (search?.isLoading ?? false));
    final List<MemberOverview> matches = searching || _wanted.isEmpty
        ? const <MemberOverview>[]
        : search?.value ?? const <MemberOverview>[];

    return PopScope(
      canPop: !sending,
      child: Padding(
        // The keyboard's height, so the editor and Send stay above it.
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceLg,
            Brand.spaceMd,
            Brand.spaceMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('New message', style: theme.textTheme.titleLarge),
              const SizedBox(height: Brand.spaceXs),
              Text(
                'It is queued first, then sent.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),
              TextField(
                key: newMessageToKey,
                controller: _to,
                enabled: !sending,
                keyboardType: TextInputType.phone,
                autocorrect: false,
                onChanged: _onToChanged,
                decoration: InputDecoration(
                  labelText: 'To',
                  hintText: "98XXXXXXXX or a member's name",
                  errorText: _toError,
                ),
              ),
              if (searching) const SkeletonRows(count: 2, horizontalPadding: 0),
              if (matches.isNotEmpty)
                Card(
                  margin: const EdgeInsets.only(top: Brand.spaceXs),
                  child: Column(
                    children: <Widget>[
                      for (final MemberOverview member in matches)
                        ListTile(
                          dense: true,
                          title: Text(
                            member.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(member.phone),
                          onTap: () => _pick(member),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: Brand.spaceMd),
              TextField(
                key: newMessageBodyKey,
                controller: _body,
                enabled: !sending,
                minLines: 4,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Message',
                  alignLabelWithHint: true,
                  errorText: _bodyError ?? (tooLong ? kTooLongMessage : null),
                ),
              ),
              const SizedBox(height: Brand.spaceXs),
              SmsCounter(body: body),
              const SizedBox(height: Brand.spaceMd),
              if (_failure != null) ...<Widget>[
                FailureView(failure: _failure!),
                const SizedBox(height: Brand.spaceMd),
              ],
              FilledButton.icon(
                key: newMessageSendKey,
                onPressed: canSend ? _send : null,
                icon: const Icon(Icons.send_outlined),
                label: Text(sending ? 'Sending…' : 'Send'),
              ),
              TextButton(
                onPressed: sending ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
