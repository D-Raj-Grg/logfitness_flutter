// "Send now" next to an automatic message: the same wording, to everyone it
// applies to today, without waiting for the nightly run (owner only).
//
// Mirrors `logfitness_saas/components/notifications/send-now-dialog.tsx`
// sentence for sentence: who it goes to, how many people that is and who is
// left out, one real message as it will read, a way to try it on one number
// first, and a Send button that says how many.
//
// WHY A SHEET AND NOT AN `AlertDialog`
//
// The console has a dialog because it has a desktop. This has a count box, a
// sample message, a checkbox and a phone-number field with a keyboard; inside
// an `AlertDialog` the Send button would end up behind the keyboard. A
// scroll-controlled modal sheet takes the height it needs and gets out of the
// keyboard's way (`member_message_sheet.dart` made the same call).
//
// Outcomes that happen while the sheet is open -- a refused send, a test that
// was queued -- are written inside the sheet, not as snackbars: a snackbar
// belongs to the Scaffold underneath and is covered by the sheet. Only the
// final "queued" message, which closes the sheet, goes to a snackbar.
//
// **The saved wording is what goes out.** The preview and the send are both
// rendered in Postgres from what is stored, so an unsaved edit in the wording
// box is not part of either; the sheet says so when there is one.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/send_now.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/settings/notifications/send_now_controller.dart';

/// Who each message goes to when sent by hand. `AUDIENCE` upstream, verbatim;
/// it mirrors `send_now_candidates`.
const Map<NotificationEvent, String>
kSendNowAudience = <NotificationEvent, String>{
  NotificationEvent.renewalReminder:
      'Members whose plan ends between today and the reminder’s days ahead, and who have not renewed.',
  NotificationEvent.duesReminder:
      'Members with money still owing (at least the dues rule’s minimum).',
  NotificationEvent.birthdayGreeting: 'Members whose birthday is today.',
  NotificationEvent.visitorFollowUp:
      'Open visitors (new or contacted) who came in the last 30 days.',
};

/// Opens the sheet. Returns true when a send was queued.
Future<bool?> showSendNowSheet(
  BuildContext context, {
  required NotificationEvent event,
  required bool unsaved,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) =>
        SendNowSheet(event: event, unsaved: unsaved),
  );
}

/// The sheet's contents. Public so a test can pump it without a navigator.
class SendNowSheet extends ConsumerStatefulWidget {
  const SendNowSheet({required this.event, required this.unsaved, super.key});

  final NotificationEvent event;

  /// The wording box it was opened from holds changes that are not saved yet.
  final bool unsaved;

  @override
  ConsumerState<SendNowSheet> createState() => _SendNowSheetState();
}

class _SendNowSheetState extends ConsumerState<SendNowSheet> {
  final TextEditingController _testPhone = TextEditingController();

  SendNowPreview? _preview;
  AppFailure? _loadFailure;
  bool _includeRecent = false;
  bool _sending = false;
  bool _testing = false;
  String? _sendError;
  String? _testNote;
  bool _testNoteIsError = false;

  @override
  void initState() {
    super.initState();
    // Whether Send test is on depends on what is typed.
    _testPhone.addListener(_rebuild);
    unawaited(_load());
  }

  @override
  void dispose() {
    _testPhone
      ..removeListener(_rebuild)
      ..dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final SendNowPreviewResult result = await ref
        .read(sendNowControllerProvider.notifier)
        .loadPreview(widget.event);
    if (!mounted) return;
    setState(() {
      switch (result) {
        case SendNowPreviewLoaded(:final SendNowPreview preview):
          _preview = preview;
        case SendNowPreviewFailed(:final AppFailure failure):
          _loadFailure = failure;
      }
    });
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _sendError = null;
    });
    // Read before the pop: after it this context's Scaffold is gone.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    final SendNowActionResult result = await ref
        .read(sendNowControllerProvider.notifier)
        .send(widget.event, includeRecent: _includeRecent);

    switch (result) {
      case SendNowQueued(:final String message):
        // Said even if the sheet is already gone: the send went through, and
        // "nothing to report" about the one action that texts every member
        // would invite pressing it again. The messenger was read above.
        // `pop`, not `maybePop`: the `PopScope` below is still holding the
        // sheet open while `_sending` is true, and this is the one close it
        // exists to let through. Only while the sheet is still the top route:
        // a swipe closes it past the `PopScope`, and for as long as it slides
        // away it is still mounted, so a bare `pop` would take the screen
        // underneath with it.
        if (route?.isCurrent ?? false) navigator.pop(true);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case SendNowActionFailed(:final AppFailure failure):
        if (!mounted) return;
        // Verbatim, and the sheet stays open: "There is no SIM or SMS gateway
        // set up yet", "This message has no wording yet" are whole sentences.
        setState(() {
          _sending = false;
          _sendError = failure.message;
        });
      case SendNowTestQueued():
        if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendTest(String body) async {
    setState(() {
      _testing = true;
      _testNote = null;
    });
    final SendNowActionResult result = await ref
        .read(sendNowControllerProvider.notifier)
        .sendTest(body: body, to: _testPhone.text);
    if (!mounted) return;

    setState(() {
      _testing = false;
      switch (result) {
        case SendNowTestQueued(:final String message):
          _testNote = message;
          _testNoteIsError = false;
        case SendNowActionFailed(:final AppFailure failure):
          _testNote = failure.message;
          _testNoteIsError = true;
        case SendNowQueued():
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final SendNowPreview? preview = _preview;
    final bool busy = _sending || _testing;
    final int reach = preview?.reach(includeRecent: _includeRecent) ?? 0;
    final String label = notificationEventLabel(widget.event);
    final String? sample = preview?.sampleBody;

    return PopScope(
      // Not while the send is in flight: closing the sheet would hide the
      // answer to the action that texts every member.
      canPop: !_sending,
      child: Padding(
        // The keyboard's height, so the number field and Send stay above it.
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
                'Send the ${label.toLowerCase()} now',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Brand.spaceXs),
              Text(
                kSendNowAudience[widget.event] ?? '',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),

              if (widget.unsaved) ...<Widget>[
                Container(
                  key: const ValueKey<String>('send-now-unsaved'),
                  padding: const EdgeInsets.all(Brand.spaceSm),
                  decoration: BoxDecoration(
                    color: scheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(Brand.radiusMedium),
                  ),
                  child: Text(
                    'The wording box has unsaved changes. This sends the saved '
                    'wording; save first if you want the new one.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: Brand.spaceMd),
              ],

              _CountBox(
                preview: preview,
                failure: _loadFailure,
                reach: reach,
                includeRecent: _includeRecent,
                nameWord: widget.event == NotificationEvent.visitorFollowUp
                    ? 'visitor'
                    : 'member',
              ),

              if (preview != null && preview.recent > 0)
                CheckboxListTile(
                  key: const ValueKey<String>('send-now-recent'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _includeRecent,
                  title: Text(
                    'Include the ${preview.recent} reminded in the last 3 days',
                  ),
                  onChanged: busy
                      ? null
                      : (bool? on) =>
                            setState(() => _includeRecent = on ?? false),
                ),

              if (sample != null && sample.isNotEmpty) ...<Widget>[
                const SizedBox(height: Brand.spaceSm),
                Container(
                  key: const ValueKey<String>('send-now-sample'),
                  padding: const EdgeInsets.all(Brand.spaceSm),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(Brand.radiusMedium),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${preview?.sampleName} would read',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Brand.spaceXs),
                      Text(sample),
                    ],
                  ),
                ),
                const SizedBox(height: Brand.spaceMd),
                _TestOnOneNumber(
                  controller: _testPhone,
                  enabled: !busy && _testPhone.text.trim().isNotEmpty,
                  testing: _testing,
                  note: _testNote,
                  noteIsError: _testNoteIsError,
                  onSend: () => unawaited(_sendTest(sample)),
                ),
              ],

              const SizedBox(height: Brand.spaceMd),
              if (_sendError != null) ...<Widget>[
                Text(
                  _sendError!,
                  key: const ValueKey<String>('send-now-error'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.error,
                  ),
                ),
                const SizedBox(height: Brand.spaceSm),
              ],
              FilledButton(
                key: const ValueKey<String>('send-now-send'),
                onPressed:
                    busy || preview == null || !preview.canSend || reach == 0
                    ? null
                    : () => unawaited(_send()),
                child: Text(_sending ? 'Queueing…' : 'Send to $reach'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "N people will be texted", and why that is not everyone who matches.
class _CountBox extends StatelessWidget {
  const _CountBox({
    required this.preview,
    required this.failure,
    required this.reach,
    required this.includeRecent,
    required this.nameWord,
  });

  final SendNowPreview? preview;
  final AppFailure? failure;
  final int reach;
  final bool includeRecent;
  final String nameWord;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final SendNowPreview? p = preview;

    final Widget content;
    if (failure != null) {
      content = Text(
        failure!.message,
        style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error),
      );
    } else if (p == null) {
      content = Text(
        'Counting…',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$reach ${reach == 1 ? 'person' : 'people'} will be texted',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: Brand.spaceXs),
          Text(
            '${p.total} $nameWord${p.total == 1 ? '' : 's'} match'
            '${p.recent > 0 ? ' · ${p.recent} already got it in the last 3 days${includeRecent ? '' : ' (left out)'}' : ''}'
            '${p.noNumber > 0 ? ' · ${p.noNumber} with no usable number, left out' : ''}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (!p.canSend) ...<Widget>[
            const SizedBox(height: Brand.spaceXs),
            Text(
              'No SIM or SMS gateway is set up, so nothing would go out.',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ],
        ],
      );
    }

    return Container(
      key: const ValueKey<String>('send-now-count'),
      padding: const EdgeInsets.all(Brand.spaceSm),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(Brand.radiusMedium),
      ),
      child: content,
    );
  }
}

/// "Try it on one number first": the sample above, word for word, to one
/// number, before it goes to everyone.
class _TestOnOneNumber extends StatelessWidget {
  const _TestOnOneNumber({
    required this.controller,
    required this.enabled,
    required this.testing,
    required this.note,
    required this.noteIsError,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool testing;
  final String? note;
  final bool noteIsError;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Try it on one number first', style: theme.textTheme.titleSmall),
        const SizedBox(height: Brand.spaceSm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: TextField(
                key: const ValueKey<String>('send-now-test-phone'),
                controller: controller,
                keyboardType: TextInputType.phone,
                inputFormatters: <TextInputFormatter>[
                  LengthLimitingTextInputFormatter(20),
                ],
                decoration: const InputDecoration(
                  labelText: 'Number to send the test to',
                  hintText: '98XXXXXXXX',
                ),
              ),
            ),
            const SizedBox(width: Brand.spaceSm),
            OutlinedButton(
              key: const ValueKey<String>('send-now-test-send'),
              onPressed: enabled ? onSend : null,
              child: Text(testing ? 'Sending…' : 'Send test'),
            ),
          ],
        ),
        const SizedBox(height: Brand.spaceXs),
        Text(
          note ?? 'The message above, word for word, to this number only.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: note == null
                ? scheme.onSurfaceVariant
                : noteIsError
                ? scheme.error
                : scheme.primary,
          ),
        ),
      ],
    );
  }
}
