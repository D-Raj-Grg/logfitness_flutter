// What the messages actually say.
//
// Port of `logfitness_saas/components/notifications/template-editor.tsx`: the
// per-event variable list, the sample values and the rough preview are copied
// from it, so a gym that drafts its renewal reminder on a laptop and reads it
// back on a phone sees the same sentence both times.
//
// Two things this screen is careful about.
//
// **The preview is rough, and says so.** The message that actually goes out is
// rendered in Postgres by `render_notification_template`, which is what makes
// the nightly sweep, the console and this app agree; substituting here is only
// to show the shape while someone is typing.
//
// **It counts segments, not characters.** Segments are what turn into money. A
// Devanagari body is UCS-2, so a segment is 70 characters instead of 160 and a
// reminder that fits in one English message is usually three Nepali ones
// (`logfitness_saas/docs/notifications.md` §1). That is the entire reason
// `smsSegments` exists.
//
// **The three invite wordings must keep `{{pin}}`.** `app_invite`,
// `app_invite_ios` and `app_invite_android` each carry the member's new PIN, and
// the database refuses a wording where `{{pin}}` touches a letter, a digit or
// another placeholder (`app_invite_pin_ok`). So those three show the console's
// hint, turn red while the rule is broken, and cannot be saved until it holds
// (Task 4.4, deferred from Task 0.1). The placeholder chips drop a token in with
// a space around it for the same reason.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/notification_template.dart';
import 'package:logfitness_flutter/data/notifications/send_now.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/placeholders.dart';
import 'package:logfitness_flutter/domain/format/sms_segments.dart';
import 'package:logfitness_flutter/domain/validation/app_invite_pin.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/settings/notifications/disclosure.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_actions.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/send_now_sheet.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// Which placeholders actually carry a value for each reason. `VARIABLES`
/// upstream. Offering one that resolves to nothing is how a reminder ships with
/// a blank where a date should be.
const Map<NotificationEvent, List<String>> kTemplateVariables =
    <NotificationEvent, List<String>>{
      NotificationEvent.renewalReminder: <String>[
        'member_name',
        'gym_name',
        'branch_name',
        'plan_name',
        'end_date',
        'days_left',
      ],
      NotificationEvent.duesReminder: <String>[
        'member_name',
        'gym_name',
        'branch_name',
        'due_amount',
      ],
      NotificationEvent.birthdayGreeting: <String>[
        'member_name',
        'gym_name',
        'branch_name',
      ],
      NotificationEvent.visitorWelcome: <String>[
        'visitor_name',
        'gym_name',
        'branch_name',
        'plan_name',
        'visited_on',
      ],
      NotificationEvent.visitorFollowUp: <String>[
        'visitor_name',
        'gym_name',
        'branch_name',
        'plan_name',
        'visited_on',
      ],
      NotificationEvent.memberWelcome: <String>[
        'member_name',
        'gym_name',
        'branch_name',
        'plan_name',
        'start_date',
        'end_date',
      ],
      // `due_amount` here is what is left on that invoice *after* the payment,
      // which on the last instalment is Rs 0.
      NotificationEvent.paymentReceived: <String>[
        'member_name',
        'gym_name',
        'branch_name',
        'amount',
        'due_amount',
        'invoice_no',
        'paid_on',
      ],
      NotificationEvent.duesCleared: <String>[
        'member_name',
        'gym_name',
        'branch_name',
        'amount',
        'invoice_no',
      ],
      // `period` and `payment_line` are whole phrases the database builds.
      NotificationEvent.membershipRenewed: <String>[
        'member_name',
        'gym_name',
        'branch_name',
        'plan_name',
        'start_date',
        'end_date',
        'period',
        'amount',
        'due_amount',
        'payment_line',
      ],
      // The three "Invite to the app" wordings -- page (`app_link`), iPhone,
      // Android -- share one list upstream (`INVITE_VARIABLES`). Each must keep
      // `{{pin}}`, which the database enforces; `login_id` is the card number,
      // else the phone. `pin_reset` has no entry: it is not a template, the
      // database writes its body.
      NotificationEvent.appInvite: _kInviteVariables,
      NotificationEvent.appInviteIos: _kInviteVariables,
      NotificationEvent.appInviteAndroid: _kInviteVariables,
    };

// One list for the editor and the invite sheet, so they cannot drift apart.
const List<String> _kInviteVariables = kAppInvitePlaceholders;

/// What the rough preview substitutes. `SAMPLE` upstream, verbatim.
const Map<String, String> kTemplateSampleValues = <String, String>{
  'member_name': 'Ram Thapa',
  'gym_name': 'Lord of Gyms',
  'branch_name': 'Thamel',
  'plan_name': 'Monthly',
  'end_date': '16 Sep 2026',
  'days_left': '7',
  'due_amount': 'Rs 2,000',
  'visitor_name': 'Bina Gurung',
  'visited_on': '12 Sep 2026',
  'start_date': '20 Sep 2026',
  'amount': 'Rs 2,500',
  'invoice_no': 'INV000241',
  'paid_on': '20 Sep 2026',
  'period': 'from 20 Sep 2026 to 20 Oct 2026',
  'payment_line': 'Received Rs 2,500, thank you.',
  // The invite wordings. `pin` is a fixed sample, never a real PIN.
  'first_name': 'Ram',
  'login_id': '0042',
  'pin': '123456',
  'app_link': 'https://lordofgyms.com/app',
  'ios_link': 'https://apps.apple.com/app/id6832487768',
  'android_link': 'https://example.com/log-fitness.apk',
};

final RegExp _placeholder = RegExp(r'\{\{([a-z_]+)\}\}');
final RegExp _runsOfSpaces = RegExp(' {2,}');

/// A rough local preview. See the file header: the real render happens in
/// Postgres, and this is here to show the shape while someone types.
String previewTemplateBody(String body) {
  return body
      .replaceAllMapped(
        _placeholder,
        (Match match) => kTemplateSampleValues[match.group(1)] ?? '',
      )
      .replaceAll(_runsOfSpaces, ' ')
      .trim();
}

class TemplateEditor extends ConsumerWidget {
  const TemplateEditor({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Edits apply to messages queued from now on.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const InfoButton(
              title: 'Wording',
              message:
                  'Anything already in the log keeps the words it was sent '
                  'with. The preview is rough: the message that goes out is put '
                  'together by the database, so the nightly reminders and this '
                  'screen always use the same wording.',
            ),
          ],
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              for (final NotificationEvent event in kEditableTemplateEvents)
                _TemplateSlot(event: event),
            ],
          ),
        ),
      ],
    );
  }
}

/// One event's wording, resolved through the database.
class _TemplateSlot extends ConsumerStatefulWidget {
  const _TemplateSlot({required this.event});

  final NotificationEvent event;

  @override
  ConsumerState<_TemplateSlot> createState() => _TemplateSlotState();
}

class _TemplateSlotState extends ConsumerState<_TemplateSlot> {
  // Kept here because a save rebuilds the card below, which must stay open.
  // Not PageStorage: the message field's scroll position would share its slot.
  bool _open = false;

  NotificationEvent get event => widget.event;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<NotificationTemplatePreview?> preview = ref.watch(
      notificationTemplatePreviewProvider(event),
    );
    final AsyncValue<String> locale = ref.watch(notificationLocaleProvider);

    // A save re-reads every wording; keep the rows while it does.
    final NotificationTemplatePreview? current = preview.hasError
        ? null
        : preview.value;
    if (current != null) return _card(current, locale.value);

    return ListTile(
      dense: true,
      title: Text(notificationEventLabel(event)),
      subtitle: AsyncValueView<NotificationTemplatePreview?>(
        skeleton: const SkeletonRows(count: 1, horizontalPadding: 0),
        value: preview,
        onRetry: () =>
            ref.invalidate(notificationTemplatePreviewProvider(event)),
        // `notification_template_preview` returns the gym's own row or, failing
        // that, the built-in, so for an editable event this should never be
        // empty. Should never is not never: without this, a null resolves to a
        // blank editor with no explanation, and Save then answers "The message
        // cannot be empty" about a box the app emptied itself.
        isEmpty: (NotificationTemplatePreview? resolved) => resolved == null,
        emptyMessage:
            'There is no built-in wording for this reminder yet, so there is '
            'nothing to edit here.',
        data: (NotificationTemplatePreview? _) => const SizedBox.shrink(),
      ),
    );
  }

  Widget _card(NotificationTemplatePreview resolved, String? locale) =>
      _TemplateCard(
        // Rebuilt from whatever the database resolved after a save or a reset,
        // rather than keeping the text that was on screen: "reset to built-in"
        // is exactly the case where those two differ.
        key: ValueKey<String>(
          '${event.wire}-${resolved.templateId}-${resolved.body.length}',
        ),
        event: event,
        preview: resolved,
        initiallyExpanded: _open,
        onExpansionChanged: (bool open) => _open = open,
        // The locale the gym actually sends in, never a Dart-side `'en'`. A
        // Nepali gym previewing English while sending Nepali is a bug nobody
        // reports, because the preview looks right to the person reading it.
        locale: locale,
      );
}

class _TemplateCard extends ConsumerStatefulWidget {
  const _TemplateCard({
    required this.event,
    required this.preview,
    required this.locale,
    required this.initiallyExpanded,
    required this.onExpansionChanged,
    super.key,
  });

  final bool initiallyExpanded;
  final ValueChanged<bool> onExpansionChanged;

  final NotificationEvent event;
  final NotificationTemplatePreview? preview;

  /// Null while `org_notification_locale` is still in flight. Saving is held
  /// back until it lands rather than guessed at.
  final String? locale;

  @override
  ConsumerState<_TemplateCard> createState() => _TemplateCardState();
}

class _TemplateCardState extends ConsumerState<_TemplateCard> {
  late final TextEditingController _body;

  @override
  void initState() {
    super.initState();
    _body = TextEditingController(text: widget.preview?.body ?? '');
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  void _append(String variable) {
    // With a space on each side unless one is already there, so a token never
    // glues onto a word -- `{{pin}}` touching one is refused by the database.
    final PlaceholderInsertion next = insertPlaceholder(
      _body.text,
      '{{$variable}}',
    );
    _body.value = TextEditingValue(
      text: next.text,
      selection: TextSelection.collapsed(offset: next.cursor),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final NotificationEvent event = widget.event;
    final bool orgOwned = widget.preview?.isOrgOwned ?? false;
    final bool saving = ref.watch(notificationSettingsActionsProvider);
    final SmsSegments segments = smsSegments(_body.text);
    final bool visitor =
        event == NotificationEvent.visitorWelcome ||
        event == NotificationEvent.visitorFollowUp;
    // "Send now" belongs to the wording, as on the console: it sends this
    // message, as saved, to everyone it applies to today. Owner only -- the
    // two RPCs refuse anyone else with `42501` -- and the card checks it
    // itself rather than relying on the screen around it, because this is the
    // one button here that texts every member.
    final bool canSendNow =
        kSendNowEvents.contains(event) &&
        ref
            .watch(staffCapabilitiesProvider)
            .contains(StaffCapability.configureNotifications);
    // The invite wordings are the only ones with a rule about their content.
    final bool invite = isAppInviteEvent(event);
    final bool pinOk = !invite || appInvitePinOk(_body.text);

    return ExpansionTile(
      key: ValueKey<String>('template-tile-${event.wire}'),
      initiallyExpanded: widget.initiallyExpanded,
      onExpansionChanged: widget.onExpansionChanged,
      expansionAnimationStyle: disclosureAnimation(context),
      dense: true,
      shape: const Border(),
      collapsedShape: const Border(),
      childrenPadding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        0,
        Brand.spaceMd,
        Brand.spaceMd,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              notificationEventLabel(event),
              style: theme.textTheme.bodyLarge,
            ),
          ),
          if (orgOwned) ...<Widget>[
            const SizedBox(width: Brand.spaceSm),
            Container(
              key: ValueKey<String>('template-ownership-${event.wire}'),
              padding: const EdgeInsets.symmetric(horizontal: Brand.spaceSm),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(Brand.radiusSmall),
              ),
              child: Text(
                'Yours',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        previewTemplateBody(_body.text),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      children: <Widget>[
        Wrap(
          spacing: Brand.spaceXs,
          runSpacing: Brand.spaceXs,
          children: <Widget>[
            for (final String variable
                in kTemplateVariables[event] ?? const <String>[])
              ActionChip(
                key: ValueKey<String>('template-var-${event.wire}-$variable'),
                label: Text('{{$variable}}'),
                visualDensity: VisualDensity.compact,
                onPressed: () => _append(variable),
              ),
          ],
        ),
        if (invite) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          Text(
            pinOk
                ? 'Keep {{pin}} in the text: the member needs it to sign in. '
                      '$kAppInvitePinHint Sent from a member\u2019s page with '
                      'Invite to the app.'
                : '$kAppInvitePinMessage $kAppInvitePinHint',
            key: ValueKey<String>('template-pin-hint-${event.wire}'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: pinOk
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: Brand.spaceSm),

        TextField(
          key: ValueKey<String>('template-body-${event.wire}'),
          controller: _body,
          minLines: 3,
          maxLines: 6,
          // The database writes `left(btrim(body), 1000)`, so a longer message
          // is silently shortened server-side. Capping here means the person
          // typing sees the limit instead of discovering it in the log.
          maxLength: kNotificationBodyMaxLength,
          onChanged: (String _) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Message'),
        ),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Brand.spaceSm),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(Brand.radiusSmall),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                visitor ? 'A visitor would read' : 'A member would read',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceXs),
              Text(
                previewTemplateBody(_body.text),
                key: ValueKey<String>('template-preview-${event.wire}'),
              ),
              const SizedBox(height: Brand.spaceXs),
              Text(
                segments.unicode
                    ? '${segments.count} SMS (Nepali text sends as Unicode, so a message is '
                          '${segments.perSegment} characters and costs more)'
                    : '${segments.count} SMS',
                key: ValueKey<String>('template-segments-${event.wire}'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: Brand.spaceSm),
        Wrap(
          spacing: Brand.spaceSm,
          children: <Widget>[
            OutlinedButton(
              key: ValueKey<String>('template-save-${event.wire}'),
              // An invite wording that would lose its PIN is not offered for
              // saving; the hint above says why, and the save controller
              // refuses it independently.
              onPressed: (saving || widget.locale == null || !pinOk)
                  ? null
                  : () => unawaited(_save()),
              child: const Text('Save wording'),
            ),
            // Offered only when the gym has its own row. There is nothing to
            // reset when the built-in is already what is being used, and a
            // button that deletes nothing is a button that looks broken.
            if (orgOwned)
              TextButton(
                key: ValueKey<String>('template-reset-${event.wire}'),
                onPressed: saving ? null : () => unawaited(_reset()),
                child: const Text('Use the standard wording'),
              ),
            if (canSendNow)
              TextButton(
                key: ValueKey<String>('template-send-now-${event.wire}'),
                // Read when pressed: the sheet is told whether the box holds
                // wording that is not saved yet, because what goes out is the
                // saved wording.
                onPressed: () => unawaited(
                  showSendNowSheet(
                    context,
                    event: event,
                    unsaved: _body.text != (widget.preview?.body ?? ''),
                  ),
                ),
                child: const Text('Send now'),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _save() async {
    final String? locale = widget.locale;
    if (locale == null) return;

    await _report(
      ref
          .read(notificationSettingsActionsProvider.notifier)
          .saveTemplate(
            event: widget.event,
            // SMS only, as on the console: Viber and email reuse the SMS
            // wording until a gym asks for a second draft.
            channel: NotificationChannel.sms,
            locale: locale,
            body: _body.text,
          ),
    );
  }

  Future<void> _reset() async {
    final String? templateId = widget.preview?.templateId;
    if (templateId == null) return;
    await _report(
      ref
          .read(notificationSettingsActionsProvider.notifier)
          .resetTemplate(templateId),
    );
  }

  Future<void> _report(Future<SettingsActionResult> pending) async {
    final SettingsActionResult result = await pending;
    if (!mounted) return;

    switch (result) {
      case SettingsActionSucceeded(:final String message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case SettingsActionFailed(:final AppFailure failure):
        showFailureSnackBar(context, failure);
    }
  }
}
