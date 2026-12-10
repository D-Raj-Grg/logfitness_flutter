// The reply box under an open thread.
//
// Mirrors `components/phone/thread-composer.tsx`: a message goes to the thread's
// own number, a number that is not a Nepali mobile (a short code, an operator's
// sender name) cannot be answered by SMS and says so, and the text is cleared
// only once the send is accepted so a refused message is not lost.
//
// On a phone Enter is a new line, as in every chat app; Send is the button.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';
import 'package:logfitness_flutter/domain/validation/phone_send.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/phone/member_chat.dart';
import 'package:logfitness_flutter/features/phone/phone_actions_controller.dart';
import 'package:logfitness_flutter/features/phone/widgets/sms_counter.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';

const Key replyFieldKey = ValueKey<String>('phone-reply-field');
const Key replySendKey = ValueKey<String>('phone-reply-send');

class ReplyComposer extends ConsumerStatefulWidget {
  const ReplyComposer({
    required this.msisdn,
    this.autofocus = false,
    this.offerQuickTexts = false,
    super.key,
  });

  final String msisdn;
  final bool autofocus;

  /// Whether to offer the quick texts while the box is empty. A tap only fills
  /// the box; Send is still the person's.
  final bool offerQuickTexts;

  @override
  ConsumerState<ReplyComposer> createState() => _ReplyComposerState();
}

class _ReplyComposerState extends ConsumerState<ReplyComposer> {
  final TextEditingController _body = TextEditingController();
  final FocusNode _focus = FocusNode();

  /// The sentence for what was wrong with the last attempt, until the next edit.
  String? _error;

  @override
  void initState() {
    super.initState();
    _body.addListener(_onChanged);
  }

  @override
  void dispose() {
    _body
      ..removeListener(_onChanged)
      ..dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    // The counter is derived from the text; an error is about the last text.
    setState(() => _error = null);
  }

  void _fill(String text) {
    _body.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _focus.requestFocus();
  }

  Future<void> _send() async {
    final PhoneActionResult result = await ref
        .read(phoneActionsProvider.notifier)
        .reply(msisdn: widget.msisdn, body: _body.text);
    if (!mounted) return;

    switch (result) {
      case PhoneActionSucceeded():
        // Cleared only now, so a refused message is not lost.
        _body.clear();
      case PhoneActionInvalid(:final String message):
        setState(() => _error = message);
      case PhoneActionFailed(:final failure):
        // Verbatim, and the text stays. No retry for a refusal: pressing it
        // again produces the same refusal.
        showFailureSnackBar(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    if (!isNepaliMobile(widget.msisdn)) {
      return Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Text(
          'Replies go to Nepali mobile numbers only. This sender cannot be '
          'answered by SMS.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final bool sending = ref.watch(phoneActionsProvider);
    final String text = _body.text;
    final bool empty = text.trim().isEmpty;
    final bool tooLong = text.runes.length > kPhoneMaxChars;

    return Material(
      color: theme.colorScheme.surface,
      elevation: 1,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceSm,
            Brand.spaceSm,
            Brand.spaceSm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (widget.offerQuickTexts && text.isEmpty && !sending)
                Padding(
                  padding: const EdgeInsets.only(bottom: Brand.spaceXs),
                  child: Wrap(
                    spacing: Brand.spaceSm,
                    children: <Widget>[
                      for (final ({String label, String text}) quick
                          in quickTexts(
                            ref.watch(staffDisplayProvider).value?.orgName,
                          ))
                        ActionChip(
                          label: Text(quick.label),
                          tooltip: quick.text,
                          onPressed: () => _fill(quick.text),
                        ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: replyFieldKey,
                      controller: _body,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      enabled: !sending,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Write a reply',
                        errorText: _error ?? (tooLong ? kTooLongMessage : null),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  IconButton.filled(
                    key: replySendKey,
                    onPressed: empty || tooLong || sending ? null : _send,
                    tooltip: sending ? 'Sending' : 'Send',
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SmsCounter(body: text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
