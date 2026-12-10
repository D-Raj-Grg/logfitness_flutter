// Shared by the app-booking tests: a visitors repository that records what it
// was asked and answers from a map, and a notifications repository that exists
// to prove nothing was sent.
//
// Both fall back to `noSuchMethod` throwing, the house pattern, so a call a test
// did not expect fails loudly instead of returning a default.
import 'package:logfitness_flutter/data/notifications/notification_previews.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitor_booking.dart';
import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// An app booking for 12 Dec 2026 that nobody has marked arrived.
Visitor bookingVisitor({
  String id = 'v-1',
  String name = 'Anjali Shrestha',
  String phone = '9812345678',
  String source = kVisitorSourceApp,
  DateTime? arrivedAt,
  VisitorStatus status = VisitorStatus.isNew,
  DateTime? visitedOn,
}) =>
    Visitor(
      id: id,
      orgId: 'org-1',
      branchId: 'branch-1',
      kind: VisitorKind.enquiry,
      fullName: name,
      phone: phone,
      visitedOn: visitedOn ?? DateTime.utc(2026, 12, 12),
      status: status,
      source: source,
      arrivedAt: arrivedAt,
      createdAt: DateTime.utc(2026, 12, 10, 4),
      updatedAt: DateTime.utc(2026, 12, 10, 4),
    );

class FakeBookingsRepository implements VisitorsRepository {
  FakeBookingsRepository({List<Visitor> rows = const <Visitor>[]})
      : rows = List<Visitor>.of(rows);

  List<Visitor> rows;
  Map<String, AppBookingHint> hints = <String, AppBookingHint>{};
  int newBookings = 0;

  /// Thrown by [markVisitorArrived] when set -- an `AppFailure`, as the real
  /// repository would have mapped it.
  Object? arrivedError;

  final List<VisitorListFilter> listCalls = <VisitorListFilter>[];
  final List<String> arrivedCalls = <String>[];
  final List<List<String>?> countCalls = <List<String>?>[];

  @override
  Future<VisitorPage> listVisitors(VisitorListFilter filter) async {
    listCalls.add(filter);
    return VisitorPage(
      rows: rows,
      total: rows.length,
      page: filter.page,
      pageSize: filter.pageSize,
    );
  }

  @override
  Future<Visitor?> getVisitor(String visitorId) async {
    for (final row in rows) {
      if (row.id == visitorId) {
        return row;
      }
    }
    return null;
  }

  @override
  Future<Map<String, AppBookingHint>> listAppBookingHints(
    List<Visitor> rows,
  ) async =>
      hints;

  @override
  Future<int> countNewAppBookings([List<String>? branchIds]) async {
    countCalls.add(branchIds);
    return newBookings;
  }

  @override
  Future<void> markVisitorArrived(String visitorId) async {
    arrivedCalls.add(visitorId);
    if (arrivedError != null) {
      throw arrivedError!;
    }
    // What the RPC does: dates the visit today and moves new to contacted.
    rows = <Visitor>[
      for (final row in rows)
        if (row.id == visitorId)
          row.copyWith(
            arrivedAt: DateTime.utc(2026, 12, 12, 5),
            status: row.status == VisitorStatus.isNew
                ? VisitorStatus.contacted
                : row.status,
          )
        else
          row,
    ];
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// Records the two calls that would put a text in front of a visitor. A test
/// that expects neither asserts both lists are empty.
class FakeMessagingRepository implements NotificationsRepository {
  final List<String> sends = <String>[];
  final List<String> previews = <String>[];

  @override
  Future<String> sendVisitorNotification({
    required String visitorId,
    required NotificationEvent event,
    NotificationChannel channel = NotificationChannel.sms,
    String? body,
    String? subject,
  }) async {
    sends.add(visitorId);
    return 'n-1';
  }

  @override
  Future<VisitorMessagePreview?> previewVisitorNotification(
    String visitorId,
    NotificationEvent event, {
    NotificationChannel channel = NotificationChannel.sms,
  }) async {
    previews.add(visitorId);
    return null;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}
