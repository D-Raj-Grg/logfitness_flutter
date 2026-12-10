// Invite to the member app: one member, or many at once.
//
// Mirrors `MemberAppAccess`'s dialog in
// `logfitness_saas/components/members/member-app-access.tsx` sentence for
// sentence. One sheet serves both: a bulk invite is the same sheet with a "Who"
// picker and a head-count above it, previewed with one eligible member as the
// sample -- which is how the console builds it too.
//
// WHY A SHEET AND NOT A DIALOG: the invite has a link picker, a channel picker,
// a five-line editor for custom text and a live preview. On a phone, in a dialog,
// that is a box with a few lines of usable height once the keyboard is up and the
// Send button behind it. A scroll-controlled modal sheet takes the height it
// needs and gets out of the keyboard's way (the same call `member_message_sheet`
// makes).
//
// THREE FACTS THIS SCREEN IS CAREFUL ABOUT
//
// **Sending makes a new PIN.** The member's old PIN stops working the moment the
// invite is queued, and the sheet says so before Send, in the console's words.
//
// **The preview is the database's own rendering**, PIN masked as `••••••`. What
// the desk reads is what goes out, so Send is enabled only while the preview on
// screen was rendered for exactly the inputs on screen: a stale answer, or a
// custom text typed since the last render, leaves Send off.
//
// **Nothing here ever sees a PIN.** The invite is made and queued in Postgres;
// all that comes back is a masked destination or counts. Nothing about the PIN
// is held in widget state, and there is nothing to clear when the sheet closes.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart'
    show kCountFallback, kPreviewFallback;
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/placeholders.dart';
import 'package:logfitness_flutter/domain/format/sms_segments.dart';
import 'package:logfitness_flutter/domain/validation/app_invite_pin.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/members/app_invite_controller.dart';

/// The six dots the preview shows where the PIN will be.
const String kMaskedPin = '••••••';

/// What Custom starts from when the gym has no saved download-page wording.
const String kDefaultCustomInvite =
    'Hi {{first_name}}, get the {{gym_name}} app: {{app_link}} Sign in with '
    '{{login_id}} and PIN {{pin}}. Keep the PIN private.';

/// How long typed custom text waits before it is rendered again.
const Duration kCustomPreviewDelay = Duration(milliseconds: 400);

/// Console labels (`FORMATS`, `AUDIENCES`).
String appInviteFormatLabel(AppInviteFormat format) => switch (format) {
  AppInviteFormat.page => 'Download page',
  AppInviteFormat.ios => 'iPhone link',
  AppInviteFormat.android => 'Android link',
  AppInviteFormat.custom => 'Custom',
};

String appInviteAudienceLabel(AppInviteAudience audience) => switch (audience) {
  AppInviteAudience.notOnApp => 'Not on the app yet',
  AppInviteAudience.allActive => 'All active members',
};

String appInviteChannelLabel(AppInviteChannel channel) => switch (channel) {
  AppInviteChannel.sms => 'SMS',
  AppInviteChannel.email => 'Email',
};

/// "by SMS" / "by email" on the Send button: the console writes the channel in
/// the sentence, so only SMS keeps its capitals (the chip beside it is titled).
String _viaWord(AppInviteChannel channel) =>
    channel == AppInviteChannel.sms ? 'SMS' : 'email';

/// The word for what is missing when a member is skipped: "mobile" or "email".
String _noContactWord(AppInviteChannel channel) =>
    channel == AppInviteChannel.sms ? 'mobile' : 'email';

/// The bulk head-count, in the console's words: a headline, then the reasons
/// others are left out. Pure so a test can pin each clause.
({String headline, String detail}) appInviteBulkCountText(
  AppInviteBulkCount count,
  AppInviteAudience audience,
  AppInviteChannel channel,
) {
  final String headline =
      '${count.eligible} member${count.eligible == 1 ? '' : 's'} will get it.';
  final StringBuffer detail = StringBuffer();
  if (count.noContact > 0) {
    detail.write(
      ' ${count.noContact} skipped (no ${_noContactWord(channel)}).',
    );
  }
  if (count.recentlyInvited > 0) {
    detail.write(
      ' ${count.recentlyInvited} invited in the last 7 days, skipped.',
    );
  }
  if (audience == AppInviteAudience.notOnApp && count.onApp > 0) {
    detail.write(' ${count.onApp} already on the app, not included.');
  }
  if (audience == AppInviteAudience.allActive && count.onApp > 0) {
    detail.write(
      ' Includes ${count.onApp} already on the app: their PIN changes.',
    );
  }
  return (headline: headline, detail: detail.toString());
}

/// Opens the invite sheet for one member. [format] and [channel] are what it
/// starts on: the delivery log passes the failed invite's own.
Future<void> showAppInviteSheet(
  BuildContext context, {
  required String memberId,
  AppInviteFormat format = AppInviteFormat.page,
  AppInviteChannel channel = AppInviteChannel.sms,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does not
    // see, so a swipe mid-send would lose the result. Cancel closes it.
    showDragHandle: false,
    enableDrag: false,
    builder: (BuildContext sheetContext) => AppInviteSheet(
      memberId: memberId,
      initialFormat: format,
      initialChannel: channel,
    ),
  );
}

/// Opens the bulk invite sheet (owner and manager; the RPCs refuse anyone else).
Future<void> showBulkAppInviteSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does not
    // see, so a swipe mid-send would lose the result. Cancel closes it.
    showDragHandle: false,
    enableDrag: false,
    builder: (BuildContext sheetContext) => const AppInviteSheet.bulk(),
  );
}

/// The sheet's contents. Public so a test can pump it without a navigator.
class AppInviteSheet extends ConsumerStatefulWidget {
  const AppInviteSheet({
    required String this.memberId,
    this.initialFormat = AppInviteFormat.page,
    this.initialChannel = AppInviteChannel.sms,
    super.key,
  }) : bulk = false;

  const AppInviteSheet.bulk({super.key})
    : memberId = null,
      initialFormat = AppInviteFormat.page,
      initialChannel = AppInviteChannel.sms,
      bulk = true;

  /// The link and channel selected when the sheet opens. Never `custom`: there
  /// is no wording to start it from here.
  final AppInviteFormat initialFormat;
  final AppInviteChannel initialChannel;

  /// The member being invited; null for a bulk invite.
  final String? memberId;
  final bool bulk;

  @override
  ConsumerState<AppInviteSheet> createState() => _AppInviteSheetState();
}

class _AppInviteSheetState extends ConsumerState<AppInviteSheet> {
  late AppInviteFormat _format = widget.initialFormat;
  late AppInviteChannel _channel = widget.initialChannel;
  AppInviteAudience _audience = AppInviteAudience.notOnApp;

  final TextEditingController _custom = TextEditingController();

  /// What the preview was last asked to render for custom text. Trails
  /// [_custom] by [kCustomPreviewDelay] so typing is not a request per key.
  String _customRendered = '';
  Timer? _debounce;

  /// The gym's raw "Download page" wording, remembered from any preview that
  /// carried it, so Custom can start from it.
  String? _pageTemplate;

  /// The last preview that arrived, kept while a newer one loads so the card
  /// dims instead of flashing empty.
  AppInvitePreview? _lastShown;

  /// A member with no mobile but an email starts on email, once.
  bool _handledFirstPreview = false;

  AppFailure? _sendFailure;

  @override
  void initState() {
    super.initState();
    _custom.addListener(_onCustomChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _custom
      ..removeListener(_onCustomChanged)
      ..dispose();
    super.dispose();
  }

  void _onCustomChanged() {
    _debounce?.cancel();
    _debounce = Timer(kCustomPreviewDelay, () {
      if (mounted) setState(() => _customRendered = _custom.text);
    });
    // The counter, the pin hint and `settled` all read the live text.
    if (mounted) setState(() {});
  }

  void _pickFormat(AppInviteFormat next) {
    if (next == _format) return;
    setState(() {
      _sendFailure = null;
      if (next == AppInviteFormat.custom && _custom.text.isEmpty) {
        // Start from the gym's own wording, placeholders intact -- not from a
        // rendered preview, which loses them.
        final String start = _pageTemplate ?? kDefaultCustomInvite;
        _custom.text = start;
        _customRendered = start;
        _debounce?.cancel();
      }
      _format = next;
    });
  }

  void _pickChannel(AppInviteChannel next) {
    if (next == _channel) return;
    setState(() {
      _sendFailure = null;
      _channel = next;
    });
  }

  void _pickAudience(AppInviteAudience next) {
    if (next == _audience) return;
    setState(() {
      _sendFailure = null;
      _audience = next;
    });
  }

  void _insertPlaceholder(String name) {
    final TextSelection selection = _custom.selection;
    final PlaceholderInsertion next = insertPlaceholder(
      _custom.text,
      '{{$name}}',
      start: selection.isValid ? selection.start : null,
      end: selection.isValid ? selection.end : null,
    );
    if (next.text.length > kAppInviteCustomMax) return;
    _custom.value = TextEditingValue(
      text: next.text,
      selection: TextSelection.collapsed(offset: next.cursor),
    );
  }

  Future<void> _send({required String? memberId}) async {
    setState(() => _sendFailure = null);
    // Read before the await: after the pop this context's Scaffold is gone.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    final AppInviteController controller = ref.read(
      appInviteControllerProvider.notifier,
    );
    final String? customBody = _format == AppInviteFormat.custom
        ? _custom.text
        : null;
    final AppInviteOutcome outcome = widget.bulk
        ? await controller.sendBulk(
            audience: _audience,
            channel: _channel,
            format: _format,
            customBody: customBody,
          )
        : await controller.send(
            memberId: memberId!,
            channel: _channel,
            format: _format,
            customBody: customBody,
          );

    switch (outcome) {
      case AppInviteSucceeded(:final String message):
        // `pop`, not `maybePop`: the `PopScope` below has not rebuilt yet, so
        // it still refuses, and a sheet left open invites a second send --
        // a second PIN that kills the first. Only while the sheet is still the
        // top route, so nothing underneath is ever popped.
        if (route?.isCurrent ?? false) navigator.pop();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case AppInviteFailed(:final AppFailure failure):
        if (!mounted) return;
        // Kept on the sheet, in the database's own words. A refusal is not
        // something to retry, and nothing was queued either way.
        setState(() => _sendFailure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool bulk = widget.bulk;
    final bool sending = ref.watch(appInviteControllerProvider);

    final AsyncValue<AppInviteBulkCount>? count = bulk
        ? ref.watch(
            appInviteBulkCountProvider((
              audience: _audience,
              channel: _channel,
            )),
          )
        : null;
    final AppInviteBulkCount? bulkCount = count?.value;
    // In a bulk invite the preview member is only a sample; who can be reached
    // is in the count.
    final String? memberId = bulk ? bulkCount?.sampleMemberId : widget.memberId;
    final int bulkEligible = bulkCount?.eligible ?? 0;

    final bool custom = _format == AppInviteFormat.custom;
    final bool customBlank = custom && _custom.text.trim().isEmpty;
    final bool customWaiting = custom && _customRendered.trim().isEmpty;
    final bool settled = !custom || _custom.text == _customRendered;
    final bool customMissingPin = custom && !appInvitePinOk(_custom.text);

    final AppInvitePreviewRequest? request =
        memberId == null || customBlank || customWaiting
        ? null
        : (
            memberId: memberId,
            format: _format,
            channel: _channel,
            customBody: custom ? _customRendered : null,
          );
    final AsyncValue<AppInvitePreview>? previewAsync = request == null
        ? null
        : ref.watch(appInvitePreviewProvider(request));
    final AppInvitePreview? fresh = previewAsync?.value;

    final bool countLoading = bulk && (count?.isLoading ?? false);
    // Something is on its way: a preview, the bulk count that names the sample
    // member, or typed text still inside its debounce window.
    final bool loading =
        !customBlank &&
        ((previewAsync?.isLoading ?? false) || countLoading || customWaiting);

    if (fresh != null) {
      _lastShown = fresh;
      if (fresh.template != null) _pageTemplate = fresh.template;
      if (!_handledFirstPreview) {
        _handledFirstPreview = true;
        // SMS is the default; a member with only an email starts there.
        if (!bulk && !fresh.canSms && fresh.canEmail) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _channel = AppInviteChannel.email);
          });
        }
      }
    }
    final AppInvitePreview? shown =
        fresh ?? (loading || !settled ? _lastShown : null);

    final String? previewError = _previewError(
      bulk: bulk,
      memberId: memberId,
      customBlank: customBlank,
      previewAsync: previewAsync,
      countFailure: count?.hasError ?? false,
    );

    // Which channels can carry it, read off whatever preview is on screen so
    // the chips do not flicker while a new one loads.
    final bool smsEnabled =
        bulk ||
        shown == null ||
        shown.canSms ||
        _channel == AppInviteChannel.sms;
    final bool emailEnabled =
        bulk ||
        shown == null ||
        shown.canEmail ||
        _channel == AppInviteChannel.email;
    final String? channelProblem = bulk
        ? null
        : (_channel == AppInviteChannel.sms
              ? shown?.smsProblem
              : shown?.emailProblem);

    final String? problem = fresh?.problem;
    final bool canSend =
        !sending &&
        settled &&
        !loading &&
        fresh != null &&
        previewError == null &&
        (problem == null || problem.isEmpty) &&
        channelProblem == null &&
        !customMissingPin &&
        (!bulk || bulkEligible > 0);

    final SmsSegments? segments = shown == null
        ? null
        : smsSegments(shown.body.replaceAll(kMaskedPin, '000000'));

    return PopScope(
      // Mid-send there is nothing to cancel: the RPC is already running.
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
              Text(
                bulk ? 'Invite members to the app' : 'Invite to the app',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Brand.spaceXs),
              Text(
                bulk
                    ? 'Each member gets the download link, their own card '
                          'number or phone, and their own new PIN.'
                    : 'Sends the download link, their card number or phone, '
                          'and a new PIN.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),

              if (bulk) ...<Widget>[
                _Labelled(
                  label: 'Who',
                  child: Wrap(
                    spacing: Brand.spaceSm,
                    runSpacing: Brand.spaceXs,
                    children: <Widget>[
                      for (final AppInviteAudience a
                          in AppInviteAudience.values)
                        ChoiceChip(
                          key: ValueKey<String>(
                            'app-invite-audience-${a.wire}',
                          ),
                          label: Text(appInviteAudienceLabel(a)),
                          selected: _audience == a,
                          onSelected: sending ? null : (_) => _pickAudience(a),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Brand.spaceSm),
                _BulkCount(
                  count: count,
                  audience: _audience,
                  channel: _channel,
                ),
                const SizedBox(height: Brand.spaceMd),
              ],

              _Labelled(
                label: 'Link to send',
                child: Wrap(
                  spacing: Brand.spaceSm,
                  runSpacing: Brand.spaceXs,
                  children: <Widget>[
                    for (final AppInviteFormat f in AppInviteFormat.values)
                      ChoiceChip(
                        key: ValueKey<String>('app-invite-format-${f.wire}'),
                        label: Text(appInviteFormatLabel(f)),
                        selected: _format == f,
                        onSelected: sending ? null : (_) => _pickFormat(f),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Brand.spaceMd),

              _Labelled(
                label: 'Send by',
                child: Wrap(
                  spacing: Brand.spaceSm,
                  runSpacing: Brand.spaceXs,
                  children: <Widget>[
                    _ChannelChip(
                      channel: AppInviteChannel.sms,
                      selected: _channel == AppInviteChannel.sms,
                      enabled: smsEnabled && !sending,
                      problem: shown?.smsProblem,
                      onSelected: () => _pickChannel(AppInviteChannel.sms),
                    ),
                    _ChannelChip(
                      channel: AppInviteChannel.email,
                      selected: _channel == AppInviteChannel.email,
                      enabled: emailEnabled && !sending,
                      problem: shown?.emailProblem,
                      onSelected: () => _pickChannel(AppInviteChannel.email),
                    ),
                  ],
                ),
              ),
              if (!bulk &&
                  shown != null &&
                  !shown.canSms &&
                  _channel != AppInviteChannel.sms &&
                  shown.smsProblem != null)
                _Hint('SMS: ${shown.smsProblem}'),
              if (!bulk &&
                  shown != null &&
                  !shown.canEmail &&
                  _channel != AppInviteChannel.email &&
                  shown.emailProblem != null)
                _Hint('Email: ${shown.emailProblem}'),
              if (channelProblem != null)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceXs),
                  child: Text(
                    channelProblem,
                    key: const ValueKey<String>('app-invite-channel-problem'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: Brand.spaceMd),

              if (custom) ...<Widget>[
                _CustomEditor(
                  controller: _custom,
                  enabled: !sending,
                  missingPin: customMissingPin,
                  onInsert: _insertPlaceholder,
                ),
                const SizedBox(height: Brand.spaceMd),
              ],

              Text(
                bulk
                    ? 'Each member gets a new PIN. Their old PIN stops working.'
                    : 'Sending makes a new PIN. Their old PIN stops working.',
                key: const ValueKey<String>('app-invite-new-pin-warning'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),

              _PreviewCard(
                bulk: bulk,
                shown: shown,
                loading: loading,
                channel: _channel,
                segments: segments,
                emptyText: bulk && !countLoading && bulkEligible == 0
                    ? 'Nobody to invite.'
                    : '—',
                dimmed: loading || !settled,
              ),
              if (previewError != null)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceSm),
                  child: _Notice(
                    key: const ValueKey<String>('app-invite-preview-error'),
                    text: previewError,
                    color: scheme.error,
                  ),
                ),
              if (problem != null && problem.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceSm),
                  child: _Notice(
                    key: const ValueKey<String>('app-invite-preview-problem'),
                    text: problem,
                    // Amber in the console: it blocks Send but is not a fault.
                    color: Colors.amber.shade800,
                  ),
                ),
              if (!bulk && fresh?.link != null && fresh!.link!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceSm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Download link',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      SelectableText(
                        fresh.link!,
                        key: const ValueKey<String>('app-invite-link'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

              if (_sendFailure != null)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceMd),
                  child: _Notice(
                    key: const ValueKey<String>('app-invite-send-error'),
                    text: _sendFailure!.message,
                    color: scheme.error,
                  ),
                ),

              const SizedBox(height: Brand.spaceMd),
              Row(
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('app-invite-cancel'),
                    onPressed: sending
                        ? null
                        : () => Navigator.of(context).maybePop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey<String>('app-invite-send'),
                      onPressed: canSend
                          ? () => unawaited(_send(memberId: widget.memberId))
                          : null,
                      child: Text(
                        sending
                            ? 'Sending...'
                            : bulk
                            ? 'Send to $bulkEligible by ${_viaWord(_channel)}'
                            : 'Send invite by ${_viaWord(_channel)}',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The sentence under the preview when there is nothing to preview, or null.
  /// Order follows the console: no custom text, then the member, then the RPC's
  /// own refusal.
  String? _previewError({
    required bool bulk,
    required String? memberId,
    required bool customBlank,
    required AsyncValue<AppInvitePreview>? previewAsync,
    required bool countFailure,
  }) {
    if (customBlank) return 'Write the invite text.';
    // In bulk the count carries its own error; no member is not a fault there.
    if (memberId == null) return bulk ? null : 'Member not found.';
    final AsyncValue<AppInvitePreview>? async = previewAsync;
    if (async != null && async.hasError && !async.hasValue) {
      final Object? error = async.error;
      return error is AppFailure ? error.message : kPreviewFallback;
    }
    return null;
  }
}

/// A short muted label above a group of chips.
class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Brand.spaceXs),
        child,
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Brand.spaceXs),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.color, super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.warning_amber_rounded, size: 18, color: color),
        const SizedBox(width: Brand.spaceSm),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _ChannelChip extends StatelessWidget {
  const _ChannelChip({
    required this.channel,
    required this.selected,
    required this.enabled,
    required this.problem,
    required this.onSelected,
  });

  final AppInviteChannel channel;
  final bool selected;
  final bool enabled;

  /// Why this channel cannot carry the invite, shown as the chip's tooltip.
  final String? problem;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final Widget chip = ChoiceChip(
      key: ValueKey<String>('app-invite-channel-${channel.wire}'),
      label: Text(appInviteChannelLabel(channel)),
      selected: selected,
      onSelected: enabled ? (_) => onSelected() : null,
    );
    return problem == null ? chip : Tooltip(message: problem!, child: chip);
  }
}

/// "Who" head-count of a bulk invite: loading, failed, or the numbers.
class _BulkCount extends StatelessWidget {
  const _BulkCount({
    required this.count,
    required this.audience,
    required this.channel,
  });

  final AsyncValue<AppInviteBulkCount>? count;
  final AppInviteAudience audience;
  final AppInviteChannel channel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<AppInviteBulkCount>? async = count;
    final AppInviteBulkCount? value = async?.value;

    if (value == null) {
      if (async != null && async.hasError) {
        final Object? error = async.error;
        return Text(
          error is AppFailure ? error.message : kCountFallback,
          key: const ValueKey<String>('app-invite-bulk-count-error'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        );
      }
      return Text(
        'Counting...',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    final ({String headline, String detail}) text = appInviteBulkCountText(
      value,
      audience,
      channel,
    );
    return Text.rich(
      key: const ValueKey<String>('app-invite-bulk-count'),
      TextSpan(
        style: theme.textTheme.bodyMedium,
        children: <InlineSpan>[
          TextSpan(
            text: text.headline,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(
            text: text.detail,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The custom text box, the placeholder chips and the `{{pin}}` rule.
class _CustomEditor extends StatelessWidget {
  const _CustomEditor({
    required this.controller,
    required this.enabled,
    required this.missingPin,
    required this.onInsert,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool missingPin;
  final ValueChanged<String> onInsert;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Invite text',
          style: theme.textTheme.labelLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Brand.spaceXs),
        Wrap(
          spacing: Brand.spaceXs,
          runSpacing: Brand.spaceXs,
          children: <Widget>[
            for (final String name in kAppInvitePlaceholders)
              ActionChip(
                key: ValueKey<String>('app-invite-var-$name'),
                label: Text('{{$name}}'),
                visualDensity: VisualDensity.compact,
                onPressed: enabled ? () => onInsert(name) : null,
              ),
          ],
        ),
        const SizedBox(height: Brand.spaceSm),
        TextField(
          key: const ValueKey<String>('app-invite-custom-body'),
          controller: controller,
          enabled: enabled,
          minLines: 4,
          maxLines: 8,
          maxLength: kAppInviteCustomMax,
          decoration: const InputDecoration(labelText: 'Invite text'),
        ),
        Text(
          missingPin
              ? '$kAppInvitePinMessage $kAppInvitePinHint'
              : 'Keep {{pin}} in the text. $kAppInvitePinHint Only this '
                    'invite uses this text; the saved wording stays as it is.',
          key: const ValueKey<String>('app-invite-pin-hint'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: missingPin ? scheme.error : scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// What the member would read: the database's own rendering, PIN masked.
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.bulk,
    required this.shown,
    required this.loading,
    required this.dimmed,
    required this.channel,
    required this.segments,
    required this.emptyText,
  });

  final bool bulk;
  final AppInvitePreview? shown;
  final bool loading;
  final bool dimmed;
  final AppInviteChannel channel;
  final SmsSegments? segments;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppInvitePreview? preview = shown;
    final TextStyle? muted = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Brand.spaceSm + Brand.spaceXs),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(Brand.radiusSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  bulk
                      ? 'Each member reads (shown for one of them)'
                      : 'The member would read',
                  style: muted,
                ),
              ),
              if (!bulk && preview?.to != null)
                Text('To: ${preview!.to}', style: muted),
            ],
          ),
          if (channel == AppInviteChannel.email &&
              preview?.subject != null &&
              preview!.subject!.isNotEmpty) ...<Widget>[
            const SizedBox(height: Brand.spaceXs),
            Text(
              preview.subject!,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: Brand.spaceXs),
          if (preview == null && loading)
            const SkeletonRows(count: 1, horizontalPadding: 0)
          else
            Opacity(
              opacity: dimmed ? 0.6 : 1,
              child: Text(
                preview != null ? preview.body : emptyText,
                key: const ValueKey<String>('app-invite-preview-body'),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          if (preview != null &&
              channel == AppInviteChannel.sms &&
              segments != null) ...<Widget>[
            const SizedBox(height: Brand.spaceSm),
            Text(
              '${segments!.count} SMS'
              '${segments!.unicode ? ' (Nepali text sends as Unicode, ${segments!.perSegment} characters a message)' : ''}',
              key: const ValueKey<String>('app-invite-segments'),
              style: muted,
            ),
          ],
        ],
      ),
    );
  }
}
