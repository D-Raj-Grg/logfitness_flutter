// One conversation with one number: the messages, oldest to newest, and a box
// to answer.
//
// Mirrors `components/phone/thread-view.tsx`. Three things it does that a plain
// message list would not:
//
//   - Opening it is reading it. The unread dot clears off the list and the menu
//     badge drops, without anyone pressing anything. That lives in
//     `phone_thread_controller.dart`, so it holds however the thread was opened.
//   - It keeps itself current. Every 45 s while it is the screen on top and the
//     app is in the foreground (`PhonePoller`), whichever destination it was
//     pushed from, and at once after a reply -- which is what turns the clock
//     beside a message into a tick.
//   - It says what is automatic. Reminders and receipts share the thread with
//     what a person typed here, and are labelled as what they were.
//
// The list is reversed, which is how a chat stays pinned to its newest message:
// the scroll origin is the bottom, so a new message appears without the reader
// being moved, and a reader who has scrolled up into history is left there.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/phone/phone_polling.dart';
import 'package:logfitness_flutter/features/phone/phone_thread_controller.dart';
import 'package:logfitness_flutter/features/phone/widgets/message_bubble.dart';
import 'package:logfitness_flutter/features/phone/widgets/phone_avatar.dart';
import 'package:logfitness_flutter/features/phone/widgets/reply_composer.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_dial.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// Opens the thread for [msisdn] over whatever is on screen. [fromMember] is
/// a "Message" from outside Phone: the reply box takes focus and offers the
/// quick texts.
Future<void> openPhoneThread(
  BuildContext context,
  String msisdn, {
  bool fromMember = false,
}) {
  return Navigator.of(
    context,
  ).push<void>(phoneThreadRoute(msisdn, fromMember: fromMember));
}

/// For a caller that must push after its own context is gone.
Route<void> phoneThreadRoute(String msisdn, {bool fromMember = false}) =>
    MaterialPageRoute<void>(
      builder: (BuildContext _) =>
          PhoneThreadScreen(msisdn: msisdn, fromMember: fromMember),
    );

class PhoneThreadScreen extends ConsumerWidget {
  const PhoneThreadScreen({
    required this.msisdn,
    this.fromMember = false,
    super.key,
  });

  final bool fromMember;

  /// The thread key: a Nepali mobile as 98XXXXXXXX, or a sender name.
  final String msisdn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PhoneThread> thread = ref.watch(
      phoneThreadControllerProvider(msisdn),
    );
    final PhoneThread? loaded = thread.value;
    final String? name = loaded?.displayName;
    // `phone.reply`: without it the thread is read-only and the composer is
    // hidden, as the console's `canReply`. The console's `canOpenMember` is
    // `members.view`.
    final Set<StaffCapability> capabilities = ref.watch(
      staffCapabilitiesProvider,
    );
    final bool canReply = capabilities.contains(StaffCapability.replyFromPhone);
    final bool canOpenMember = capabilities.contains(
      StaffCapability.lookUpMember,
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: <Widget>[
            PhoneAvatar(name: name, isMember: loaded?.member != null),
            const SizedBox(width: Brand.spaceSm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    name ?? formatMsisdn(msisdn),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (name != null)
                    Text(
                      formatMsisdn(msisdn),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          if (canOpenMember && loaded?.member != null)
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: "Open ${loaded!.member!.name}'s profile",
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) =>
                      MemberDetailScreen(memberId: loaded.member!.id),
                ),
              ),
            ),
          // A sender name is not a number anyone can ring.
          if (isNepaliMobile(msisdn))
            IconButton(
              icon: const Icon(Icons.phone_outlined),
              tooltip: 'Call ${name ?? formatMsisdn(msisdn)}',
              onPressed: () => dialPhone(context, '+977$msisdn'),
            ),
        ],
      ),
      body: PhonePoller(
        onPhoneDestination: false,
        onPoll: () async {
          await ref
              .read(phoneThreadControllerProvider(msisdn).notifier)
              .refresh();
        },
        child: Column(
          children: <Widget>[
            Expanded(
              child: AsyncValueView<PhoneThread>(
                skeleton: const SkeletonBubbles(),
                value: thread,
                onRetry: () =>
                    ref.invalidate(phoneThreadControllerProvider(msisdn)),
                data: (PhoneThread value) => _Messages(thread: value),
              ),
            ),
            if (canReply)
              ReplyComposer(
                msisdn: msisdn,
                autofocus: fromMember,
                offerQuickTexts: fromMember,
              ),
          ],
        ),
      ),
    );
  }
}

/// What the thread draws, oldest first: a day heading, a message, or a note.
sealed class _Item {
  const _Item();
}

class _Day extends _Item {
  const _Day(this.label);
  final String label;
}

class _Msg extends _Item {
  const _Msg(this.message);
  final PhoneMessage message;
}

class _Note extends _Item {
  const _Note(this.text);
  final String text;
}

List<_Item> _itemsFor(List<PhoneMessage> messages, DateTime now) {
  final List<_Item> items = <_Item>[];
  for (int i = 0; i < messages.length; i++) {
    final PhoneMessage message = messages[i];
    if (i == 0 || phoneDayKey(message.at) != phoneDayKey(messages[i - 1].at)) {
      items.add(_Day(phoneDayLabel(message.at, now)));
    }
    items.add(_Msg(message));
    // What the SIM did about the word, said where it was said.
    if (message is PhoneInboundMessage) {
      if (message.keyword == PhoneKeyword.stop) {
        items.add(
          const _Note('Opted out of offers. Reminders and receipts still go.'),
        );
      } else if (message.keyword == PhoneKeyword.start) {
        items.add(const _Note('Opted back in to offers.'));
      }
    }
  }
  return items;
}

class _Messages extends StatelessWidget {
  const _Messages({required this.thread});

  final PhoneThread thread;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<_Item> items = _itemsFor(thread.messages, DateTime.now());
    final int waiting = thread.waitingCount;

    return Column(
      children: <Widget>[
        _Tags(thread: thread),
        Expanded(
          child: thread.messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Brand.spaceLg),
                    child: Text(
                      'No messages with this number yet. Write the first one '
                      'below.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  reverse: true,
                  padding: const EdgeInsets.all(Brand.spaceMd),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (BuildContext context, int index) {
                    // Reversed: index 0 is the newest.
                    return switch (items[items.length - 1 - index]) {
                      _Day(:final String label) => _DayHeading(label: label),
                      _Msg(:final PhoneMessage message) => MessageBubble(
                        message: message,
                      ),
                      _Note(:final String text) => _SystemNote(text: text),
                    };
                  },
                ),
        ),
        if (waiting > 0)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Brand.spaceMd,
              vertical: Brand.spaceXs,
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.circle, size: 6, color: theme.colorScheme.primary),
                const SizedBox(width: Brand.spaceSm),
                Text(
                  '$waiting still moving — this list updates itself',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Member / Visitor / opted out, under the app bar. Nothing when none apply.
class _Tags extends StatelessWidget {
  const _Tags({required this.thread});

  final PhoneThread thread;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final PhoneThreadMember? member = thread.member;
    if (member == null && thread.visitor == null && !thread.optedOut) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: Brand.spaceSm,
          runSpacing: Brand.spaceXs,
          children: <Widget>[
            if (member != null)
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  'Member${member.code == null ? '' : ' ${member.code}'}',
                ),
              )
            else if (thread.visitor != null)
              const Chip(
                visualDensity: VisualDensity.compact,
                label: Text('Visitor'),
              ),
            if (thread.optedOut)
              Chip(
                visualDensity: VisualDensity.compact,
                backgroundColor: scheme.tertiaryContainer,
                label: Text(
                  'Opted out of offers',
                  style: TextStyle(color: scheme.onTertiaryContainer),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DayHeading extends StatelessWidget {
  const _DayHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Brand.spaceSm),
      child: Row(
        children: <Widget>[
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Brand.spaceMd),
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

class _SystemNote extends StatelessWidget {
  const _SystemNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Brand.spaceMd - 4,
          vertical: Brand.spaceXs,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(Brand.radiusLarge),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
