// A hand-written fake of the Phone repository, and builders for the models it
// returns, shared by the Phone controller and screen tests.
//
// No mocktail (project-context.md): every member the tests do not configure
// throws, so an unexpected network read surfaces at once instead of hanging.
import 'dart:async';

import 'package:logfitness_flutter/data/phone/phone_failure.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';

PhoneConversation conversation(
  String msisdn, {
  String? memberName,
  String? visitorName,
  String body = 'Is the gym open tomorrow?',
  PhoneDirection dir = PhoneDirection.inbound,
  int unread = 0,
  DateTime? at,
}) => PhoneConversation(
  msisdn: msisdn,
  memberId: memberName == null ? null : 'm-$msisdn',
  memberName: memberName,
  visitorId: visitorName == null ? null : 'v-$msisdn',
  visitorName: visitorName,
  lastAt: at ?? DateTime.utc(2026, 12, 10, 3),
  lastBody: body,
  lastDir: dir,
  unread: unread,
);

PhoneInboundMessage inbound(
  String id, {
  String body = 'Is the gym open tomorrow?',
  bool read = false,
  PhoneKeyword? keyword,
  DateTime? at,
}) =>
    PhoneMessage.inbound(
          id: id,
          body: body,
          at: at ?? DateTime.utc(2026, 12, 10, 3),
          parts: 1,
          keyword: keyword,
          read: read,
        )
        as PhoneInboundMessage;

PhoneOutboundMessage outbound(
  String id, {
  String body = 'Yes, 6am to 9pm.',
  NotificationStatus status = NotificationStatus.sent,
  PhoneDeliveryStatus? delivery,
  NotificationEvent event = NotificationEvent.customMessage,
  String? route = 'sim',
  String? lastError,
  DateTime? at,
}) =>
    PhoneMessage.outbound(
          id: id,
          body: body,
          at: at ?? DateTime.utc(2026, 12, 10, 3, 5),
          status: status,
          deliveryStatus: delivery,
          route: route,
          event: event,
          lastError: lastError,
        )
        as PhoneOutboundMessage;

PhoneThread thread(
  String msisdn,
  List<PhoneMessage> messages, {
  String? memberName,
  String? visitorName,
  bool optedOut = false,
}) => PhoneThread(
  msisdn: msisdn,
  member: memberName == null
      ? null
      : PhoneThreadMember(id: 'm-1', name: memberName, code: 'M00094'),
  visitor: visitorName == null
      ? null
      : PhoneThreadVisitor(id: 'v-1', name: visitorName),
  optedOut: optedOut,
  messages: messages,
);

SimCall call(
  String id, {
  String? from = '9812345678',
  String? memberName,
  String? visitorName,
  DateTime? seenAt,
  DateTime? endedAt,
  int rings = 4,
  String? forwardTo,
  DateTime? startedAt,
}) => SimCall(
  id: id,
  fromMsisdn: from,
  memberId: memberName == null ? null : 'm-$id',
  visitorId: visitorName == null ? null : 'v-$id',
  memberName: memberName,
  visitorName: visitorName,
  startedAt: startedAt ?? DateTime.utc(2026, 12, 10, 2),
  endedAt: endedAt,
  rings: rings,
  forwardTo: forwardTo,
  seenAt: seenAt,
);

class FakePhoneRepository implements PhoneRepository {
  FakePhoneRepository({
    List<PhoneConversation>? conversations,
    this.threads = const <String, PhoneThread>{},
    this.counts = PhoneUnreadCounts.none,
    List<SimCall>? calls,
    List<SmsOptOut>? optOuts,
  }) : conversations = conversations ?? <PhoneConversation>[],
       calls = calls ?? <SimCall>[],
       optOuts = optOuts ?? <SmsOptOut>[];

  List<PhoneConversation> conversations;
  Map<String, PhoneThread> threads;
  PhoneUnreadCounts counts;
  List<SimCall> calls;
  List<SmsOptOut> optOuts;

  /// When set, `phoneSend` waits for it, as on a real network.
  Completer<void>? sendGate;

  /// When set, the next call to the named method throws it (once).
  final Map<String, Object> failNext = <String, Object>{};

  /// Every call, in order, as `name` or `name(args)`.
  final List<String> log = <String>[];

  int count(String name) => log
      .where((String entry) => entry == name || entry.startsWith('$name('))
      .length;

  /// What the real repository would have thrown for [name]: whatever was queued
  /// in [failNext], mapped the way `PhoneRepository` maps it -- the RPCs through
  /// `phoneFailure` (a 42501 keeps the database's sentence), the two table reads
  /// through `mapError` (a 42501 becomes the generic refusal). That the real
  /// repository does exactly this is pinned by `phone_repository_test.dart`.
  Object? _failure(String name) {
    final Object? raw = failNext.remove(name);
    if (raw == null) return null;
    return _tableReads.contains(name) ? mapError(raw) : phoneFailure(raw);
  }

  static const Set<String> _tableReads = <String>{
    'listSimCalls',
    'listSmsOptOuts',
  };

  @override
  Future<List<PhoneConversation>> phoneConversations({
    String? search,
    int limit = 50,
  }) async {
    log.add('phoneConversations(${search ?? ''})');
    final Object? failure = _failure('phoneConversations');
    if (failure != null) throw failure;
    final String? term = search?.trim().toLowerCase();
    if (term == null || term.isEmpty) {
      return List<PhoneConversation>.of(conversations);
    }
    return conversations
        .where(
          (PhoneConversation c) =>
              c.msisdn.contains(term) ||
              (c.displayName ?? '').toLowerCase().contains(term),
        )
        .toList();
  }

  @override
  Future<PhoneThread> phoneThread(String msisdn, {int limit = 100}) async {
    log.add('phoneThread($msisdn)');
    final Object? failure = _failure('phoneThread');
    if (failure != null) throw failure;
    return threads[msisdn] ?? thread(msisdn, const <PhoneMessage>[]);
  }

  @override
  Future<int> phoneMarkRead(String msisdn) async {
    log.add('phoneMarkRead($msisdn)');
    final Object? failure = _failure('phoneMarkRead');
    if (failure != null) throw failure;
    final PhoneThread? held = threads[msisdn];
    if (held != null) {
      threads[msisdn] = held.copyWith(
        messages: <PhoneMessage>[
          for (final PhoneMessage m in held.messages)
            m is PhoneInboundMessage ? m.copyWith(read: true) : m,
        ],
      );
    }
    return 1;
  }

  @override
  Future<int> phoneMarkCallsSeen() async {
    log.add('phoneMarkCallsSeen');
    final Object? failure = _failure('phoneMarkCallsSeen');
    if (failure != null) throw failure;
    calls = <SimCall>[
      for (final SimCall c in calls)
        c.seenAt == null
            ? c.copyWith(seenAt: DateTime.utc(2026, 12, 10, 4))
            : c,
    ];
    return 1;
  }

  @override
  Future<PhoneUnreadCounts> phoneUnreadCounts() async {
    log.add('phoneUnreadCounts');
    final Object? failure = _failure('phoneUnreadCounts');
    if (failure != null) throw failure;
    return counts;
  }

  /// What `phone_send` was last asked to send, as `to|body`.
  final List<String> sent = <String>[];

  @override
  Future<PhoneSendResult> phoneSend(String to, String body) async {
    log.add('phoneSend($to)');
    await sendGate?.future;
    final Object? failure = _failure('phoneSend');
    if (failure != null) throw failure;
    sent.add('$to|$body');
    return PhoneSendResult(id: 'n-${sent.length}', status: 'queued', to: to);
  }

  @override
  Future<SimCallPage> listSimCalls({int page = 1, int pageSize = 50}) async {
    log.add('listSimCalls($page,$pageSize)');
    final Object? failure = _failure('listSimCalls');
    if (failure != null) throw failure;
    final int from = (page - 1) * pageSize;
    final List<SimCall> rows = calls.skip(from).take(pageSize).toList();
    return SimCallPage(
      rows: rows,
      total: calls.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<List<SmsOptOut>> listSmsOptOuts({int limit = 500}) async {
    log.add('listSmsOptOuts');
    final Object? failure = _failure('listSmsOptOuts');
    if (failure != null) throw failure;
    return List<SmsOptOut>.of(optOuts);
  }

  @override
  Future<void> phoneSetOptOut(String msisdn, {required bool out}) async {
    log.add('phoneSetOptOut($msisdn,$out)');
    final Object? failure = _failure('phoneSetOptOut');
    if (failure != null) throw failure;
    optOuts = out
        ? <SmsOptOut>[
            SmsOptOut(
              msisdn: msisdn,
              source: 'staff',
              createdAt: DateTime.utc(2026, 12, 10),
            ),
            ...optOuts.where((SmsOptOut o) => o.msisdn != msisdn),
          ]
        : optOuts.where((SmsOptOut o) => o.msisdn != msisdn).toList();
  }
}

SmsOptOut optOut(String msisdn, {String source = 'sms_stop'}) => SmsOptOut(
  msisdn: msisdn,
  source: source,
  createdAt: DateTime.utc(2026, 12, 1, 5),
);
