// Which automatic messages go out, to whom, and when.
//
// Port of `logfitness_saas/components/notifications/rules-form.tsx`: the same
// groups, names and descriptions, and the same saving -- a switch or a time
// saves as it changes, a number saves when the owner leaves the field, and a
// write that fails puts back what was there. T-7 and T-1 are not two events but
// two rows of one `renewal_reminder` with different `offset_days`, so the name
// has to carry the timing.
//
// On the phone each rule is one row -- name, switch and a short summary -- and
// its description and fields open on tap.
//
// Money is integer paisa (CLAUDE.md). The field is edited in rupees because
// that is what an owner thinks in, and the conversion happens exactly once, at
// this render boundary, in integer arithmetic. No `double` touches it: a
// threshold that drifts by a paisa is a member chased over a rounding error.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/notification_rule.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/settings/notifications/disclosure.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_actions.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_controllers.dart';

/// What the member receives. `ruleCopy().title` upstream, verbatim.
String notificationRuleTitle(NotificationRule rule) => switch (rule.event) {
  NotificationEvent.renewalReminder =>
    rule.offsetDays == 1
        ? 'Plan ends tomorrow'
        : 'Plan ends in ${rule.offsetDays} days',
  NotificationEvent.duesReminder =>
    rule.offsetDays == 0
        ? 'Payment due'
        : 'Payment overdue by ${rule.offsetDays} days',
  NotificationEvent.paymentReceived => 'Payment receipt',
  NotificationEvent.duesCleared => 'Dues cleared',
  NotificationEvent.memberWelcome => 'New member welcome',
  NotificationEvent.membershipRenewed => 'Renewal confirmation',
  NotificationEvent.birthdayGreeting => 'Birthday wish',
  NotificationEvent.visitorWelcome => 'Visitor welcome',
  NotificationEvent.visitorFollowUp =>
    rule.offsetDays == 1
        ? 'Visitor follow-up (1 day after)'
        : 'Visitor follow-up (${rule.offsetDays} days after)',
  NotificationEvent.unknown => 'Other',
  _ => rule.event.wire.replaceAll('_', ' '),
};

/// When it goes out. `ruleCopy().when` upstream, verbatim.
String notificationRuleDescription(
  NotificationRule rule,
) => switch (rule.event) {
  NotificationEvent.renewalReminder =>
    'Reminds the member to renew before their plan runs out.',
  NotificationEvent.duesReminder =>
    rule.offsetDays == 0
        ? 'Asks the member to pay what they owe, starting the day it is owed.'
        : 'Asks the member to pay once money has been owed for '
              '${rule.offsetDays} days. Repeats until they pay.',
  NotificationEvent.paymentReceived => 'Sent each time a payment is recorded.',
  NotificationEvent.duesCleared => 'Sent when a member’s balance reaches zero.',
  NotificationEvent.memberWelcome =>
    'Sent when someone buys their first membership.',
  NotificationEvent.membershipRenewed =>
    'Sent when an existing member buys another plan. Replaces the payment '
        'receipt for that sale.',
  NotificationEvent.birthdayGreeting => 'Sent on the member’s birthday.',
  NotificationEvent.visitorWelcome =>
    'Sent when the front desk logs a new visitor.',
  NotificationEvent.visitorFollowUp =>
    'Sent only if the visitor has not joined yet.',
  _ => '',
};

/// The highest threshold this form will save: the console's Rs 10,000,000, in
/// the paisa the column stores.
const int kMinAmountCeilingPaisa = 1000000000;

/// Rupees, as typed, into the integer paisa the column stores.
///
/// Integer arithmetic throughout: the whole rupees and the paisa are parsed as
/// separate integers and combined, so nothing is ever multiplied as a double.
/// `null` for anything that is typed but is not an amount.
///
/// A blank string parses as 0, but the form never saves one: leaving the box
/// empty puts the saved amount back, as the console does.
int? rupeesFieldToPaisa(String value) {
  final String trimmed = value.trim().replaceAll(',', '');
  if (trimmed.isEmpty) return 0;

  final List<String> parts = trimmed.split('.');
  if (parts.length > 2) return null;

  final int? rupees = int.tryParse(parts.first);
  if (rupees == null || rupees < 0) return null;

  int paisa = 0;
  if (parts.length == 2) {
    // Pad "5" to "50" and truncate "567" to "56": a third decimal place is not
    // money here, and rounding it would invent a paisa the owner did not type.
    final String fraction = parts[1].padRight(2, '0').substring(0, 2);
    final int? parsed = int.tryParse(fraction);
    if (parsed == null || parsed < 0) return null;
    paisa = parsed;
  }

  return rupees * 100 + paisa;
}

/// Integer paisa back into the rupee string the field is edited as. The inverse
/// of [rupeesFieldToPaisa], and equally free of doubles.
String paisaToRupeesField(int paisa) {
  final int rupees = paisa ~/ 100;
  final int remainder = paisa % 100;
  if (remainder == 0) return '$rupees';
  return '$rupees.${remainder.toString().padLeft(2, '0')}';
}

/// The line under a closed rule.
String _ruleSummary(
  NotificationRule rule, {
  required TimeOfDay sendAt,
  required int minAmountPaisa,
  required int repeatAfterDays,
}) => <String>[
  rule.isImmediate ? 'Within a minute' : sendAtToWire(sendAt),
  if (rule.hasMinAmount) 'over Rs ${paisaToRupeesField(minAmountPaisa)}',
  if (rule.hasRepeat) 'every $repeatAfterDays days',
].join(' · ');

/// Rules grouped by what they are about. `GROUPS` upstream. A rule for any
/// other event -- one added after this build, which decodes to `unknown` -- is
/// listed under "Other", as it is there.
const List<(String, List<NotificationEvent>)> _kRuleGroups =
    <(String, List<NotificationEvent>)>[
      ('Plan renewals', <NotificationEvent>[NotificationEvent.renewalReminder]),
      (
        'Payments',
        <NotificationEvent>[
          NotificationEvent.duesReminder,
          NotificationEvent.paymentReceived,
          NotificationEvent.duesCleared,
        ],
      ),
      (
        'New and returning members',
        <NotificationEvent>[
          NotificationEvent.memberWelcome,
          NotificationEvent.membershipRenewed,
          NotificationEvent.birthdayGreeting,
        ],
      ),
      (
        'Visitors',
        <NotificationEvent>[
          NotificationEvent.visitorWelcome,
          NotificationEvent.visitorFollowUp,
        ],
      ),
    ];

class RulesForm extends ConsumerWidget {
  const RulesForm({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<NotificationRule>> rules = ref.watch(
      notificationRulesProvider,
    );

    // Every save re-reads the rules. The rows stay on screen while it does.
    final List<NotificationRule>? loaded = rules.hasError ? null : rules.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Changes save as you make them.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const InfoButton(
              title: 'When messages go out',
              message:
                  'Messages with a “Send at” time are prepared once a night at '
                  '02:30; a time earlier than that goes out the next morning. '
                  'The rest go out within a minute of the visit, sale or '
                  'payment.',
            ),
          ],
        ),
        if (loaded != null && loaded.isNotEmpty)
          ..._sections(theme, loaded)
        else
          AsyncValueView<List<NotificationRule>>(
            value: rules,
            onRetry: () => ref.invalidate(notificationRulesProvider),
            isEmpty: (List<NotificationRule> rows) => rows.isEmpty,
            emptyMessage: 'No reminders are set up for this gym yet.',
            data: (List<NotificationRule> _) => const SizedBox.shrink(),
          ),
      ],
    );
  }

  List<Widget> _sections(ThemeData theme, List<NotificationRule> rows) {
    final Set<NotificationEvent> listed = <NotificationEvent>{
      for (final (_, List<NotificationEvent> events) in _kRuleGroups) ...events,
    };
    return <Widget>[
      for (final (String title, List<NotificationEvent> events) in _kRuleGroups)
        ..._section(theme, title, <NotificationRule>[
          for (final NotificationEvent event in events)
            ...rows.where((NotificationRule rule) => rule.event == event),
        ]),
      ..._section(theme, 'Other', <NotificationRule>[
        for (final NotificationRule rule in rows)
          if (!listed.contains(rule.event)) rule,
      ], headingKey: const ValueKey<String>('rules-other-heading')),
    ];
  }

  List<Widget> _section(
    ThemeData theme,
    String title,
    List<NotificationRule> rules, {
    Key? headingKey,
  }) {
    if (rules.isEmpty) return const <Widget>[];
    return <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: Brand.spaceSm, left: Brand.spaceXs),
        child: Text(title, key: headingKey, style: theme.textTheme.titleSmall),
      ),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: <Widget>[
            for (final NotificationRule rule in rules)
              _RuleRow(key: ValueKey<String>(rule.id), rule: rule),
          ],
        ),
      ),
    ];
  }
}

class _RuleRow extends ConsumerStatefulWidget {
  const _RuleRow({required this.rule, super.key});

  final NotificationRule rule;

  @override
  ConsumerState<_RuleRow> createState() => _RuleRowState();
}

/// The parts of a rule that save on their own.
enum _RuleField { enabled, sendAt, minAmount, repeat }

class _RuleRowState extends ConsumerState<_RuleRow> {
  // What the database last agreed to; a failed write goes back to these.
  late bool _enabled;
  late TimeOfDay _sendAt;
  late int _minAmountPaisa;
  late int _repeatAfterDays;

  late final TextEditingController _minAmount;
  late final TextEditingController _repeat;
  final FocusNode _minAmountFocus = FocusNode();
  final FocusNode _repeatFocus = FocusNode();

  final Set<_RuleField> _saving = <_RuleField>{};

  @override
  void initState() {
    super.initState();
    final NotificationRule rule = widget.rule;
    _enabled = rule.enabled;
    _sendAt = rule.sendAt;
    _minAmountPaisa = rule.minAmountPaisa;
    _repeatAfterDays = rule.repeatAfterDays;
    _minAmount = TextEditingController(
      text: paisaToRupeesField(_minAmountPaisa),
    );
    _repeat = TextEditingController(text: '$_repeatAfterDays');
    _minAmountFocus.addListener(() {
      if (!_minAmountFocus.hasFocus) unawaited(_commitMinAmount());
    });
    _repeatFocus.addListener(() {
      if (!_repeatFocus.hasFocus) unawaited(_commitRepeat());
    });
  }

  /// A re-read replaces only what changed on the server, so it cannot wipe a
  /// number half typed into another field.
  @override
  void didUpdateWidget(_RuleRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final NotificationRule old = oldWidget.rule;
    final NotificationRule rule = widget.rule;
    if (rule.enabled != old.enabled) _enabled = rule.enabled;
    if (rule.sendAtLocal != old.sendAtLocal) _sendAt = rule.sendAt;
    if (rule.minAmountPaisa != old.minAmountPaisa &&
        rule.minAmountPaisa != _minAmountPaisa) {
      _minAmountPaisa = rule.minAmountPaisa;
      _minAmount.text = paisaToRupeesField(_minAmountPaisa);
    }
    if (rule.repeatAfterDays != old.repeatAfterDays &&
        rule.repeatAfterDays != _repeatAfterDays) {
      _repeatAfterDays = rule.repeatAfterDays;
      _repeat.text = '$_repeatAfterDays';
    }
  }

  @override
  void dispose() {
    _minAmountFocus.dispose();
    _repeatFocus.dispose();
    _minAmount.dispose();
    _repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final NotificationRule rule = widget.rule;
    final String about = <String>[
      notificationRuleDescription(rule),
      // These rules ride a trigger on the row that causes them, so there is no
      // hour to choose.
      if (rule.isImmediate) 'Goes out within a minute.',
    ].where((String part) => part.isNotEmpty).join(' ');

    return ExpansionTile(
      key: ValueKey<String>('rule-tile-${rule.id}'),
      expansionAnimationStyle: disclosureAnimation(context),
      controlAffinity: ListTileControlAffinity.leading,
      dense: true,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: Brand.spaceSm),
      childrenPadding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        0,
        Brand.spaceMd,
        Brand.spaceMd,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(
        notificationRuleTitle(rule),
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      subtitle: Text(
        _ruleSummary(
          rule,
          sendAt: _sendAt,
          minAmountPaisa: _minAmountPaisa,
          repeatAfterDays: _repeatAfterDays,
        ),
      ),
      trailing: Semantics(
        label: notificationRuleTitle(rule),
        child: Switch(
          key: ValueKey<String>('rule-enabled-${rule.id}'),
          value: _enabled,
          onChanged: _saving.contains(_RuleField.enabled)
              ? null
              : (bool value) => unawaited(_setEnabled(value)),
        ),
      ),
      children: <Widget>[
        if (about.isNotEmpty) Text(about),
        if (!rule.isImmediate) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          OutlinedButton.icon(
            key: ValueKey<String>('rule-time-${rule.id}'),
            icon: const Icon(Icons.schedule_outlined, size: 18),
            label: Text('Send at ${sendAtToWire(_sendAt)}'),
            onPressed: _saving.contains(_RuleField.sendAt)
                ? null
                : () => unawaited(_pickTime()),
          ),
        ],
        if (rule.hasMinAmount) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          TextField(
            key: ValueKey<String>('rule-min-amount-${rule.id}'),
            controller: _minAmount,
            focusNode: _minAmountFocus,
            readOnly: _saving.contains(_RuleField.minAmount),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            // The iOS number pad has no Done key, so a tap elsewhere is how
            // the field is left.
            onTapOutside: (_) => _minAmountFocus.unfocus(),
            decoration: InputDecoration(
              isDense: true,
              labelText: rule.event == NotificationEvent.duesReminder
                  ? 'If owing over (Rs)'
                  : 'If over (Rs)',
            ),
          ),
        ],
        if (rule.hasRepeat) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          TextField(
            key: ValueKey<String>('rule-repeat-${rule.id}'),
            controller: _repeat,
            focusNode: _repeatFocus,
            readOnly: _saving.contains(_RuleField.repeat),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            onTapOutside: (_) => _repeatFocus.unfocus(),
            decoration: const InputDecoration(
              isDense: true,
              labelText: 'Repeat every (days)',
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _setEnabled(bool value) async {
    final bool before = _enabled;
    setState(() => _enabled = value);
    await _save(
      _RuleField.enabled,
      enabled: value,
      revert: () => _enabled = before,
    );
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _sendAt,
    );
    if (picked == null || picked == _sendAt || !mounted) return;
    final TimeOfDay before = _sendAt;
    setState(() => _sendAt = picked);
    // `HH:MM` text, never a `DateTime`. A `time` column has no date and no
    // zone; parsing it into an instant invents both, and the org's timezone is
    // not the phone's.
    await _save(
      _RuleField.sendAt,
      sendAtLocal: sendAtToWire(picked),
      revert: () => _sendAt = before,
    );
  }

  Future<void> _commitMinAmount() async {
    final String typed = _minAmount.text.trim();
    final int before = _minAmountPaisa;
    void revert() {
      _minAmountPaisa = before;
      _minAmount.text = paisaToRupeesField(before);
    }

    if (typed.isEmpty) return revert();
    final int? paisa = rupeesFieldToPaisa(typed);
    if (paisa == null || paisa > kMinAmountCeilingPaisa) {
      revert();
      _fail(
        AppFailure(
          FailureKind.invalid,
          paisa == null ? 'Enter an amount' : 'That is too large',
        ),
      );
      return;
    }
    if (paisa == before) return;
    _minAmountPaisa = paisa;
    await _save(_RuleField.minAmount, minAmountPaisa: paisa, revert: revert);
  }

  Future<void> _commitRepeat() async {
    final String typed = _repeat.text.trim();
    final int before = _repeatAfterDays;
    void revert() {
      _repeatAfterDays = before;
      _repeat.text = '$before';
    }

    if (typed.isEmpty) return revert();
    // Digits only, so a failed parse is a number too long to be an int.
    final int days = int.tryParse(typed) ?? 366;
    if (days < 1 || days > 365) {
      revert();
      _fail(
        AppFailure(
          FailureKind.invalid,
          days < 1 ? 'At least 1 day' : 'At most 365 days',
        ),
      );
      return;
    }
    if (days == before) return;
    _repeatAfterDays = days;
    await _save(_RuleField.repeat, repeatAfterDays: days, revert: revert);
  }

  Future<void> _save(
    _RuleField field, {
    required VoidCallback revert,
    bool? enabled,
    int? minAmountPaisa,
    int? repeatAfterDays,
    String? sendAtLocal,
  }) async {
    setState(() => _saving.add(field));
    final SettingsActionResult result = await ref
        .read(notificationSettingsActionsProvider.notifier)
        .saveRule(
          ruleId: widget.rule.id,
          enabled: enabled,
          minAmountPaisa: minAmountPaisa,
          repeatAfterDays: repeatAfterDays,
          sendAtLocal: sendAtLocal,
        );
    if (!mounted) return;
    setState(() {
      _saving.remove(field);
      if (result is SettingsActionFailed) revert();
    });

    switch (result) {
      case SettingsActionSucceeded(:final String message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${notificationRuleTitle(widget.rule)}: $message'),
            ),
          );
      case SettingsActionFailed(:final AppFailure failure):
        _fail(failure);
    }
  }

  /// Says which message did not save: the rows save on their own, so the
  /// failure may arrive after the owner has moved on.
  void _fail(AppFailure failure) {
    if (!mounted) return;
    showFailureSnackBar(
      context,
      AppFailure(
        failure.kind,
        '${notificationRuleTitle(widget.rule)}: ${failure.message}',
      ),
    );
  }
}
