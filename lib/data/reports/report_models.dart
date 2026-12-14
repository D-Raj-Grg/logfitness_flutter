// The rows of the report functions, as plain classes (no codegen).
//
// Money is integer paisa. Dates are the date-only shape of `plain_date.dart`.
import 'package:logfitness_flutter/domain/format/plain_date.dart';

typedef Json = Map<String, dynamic>;

num _num(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
int _int(Object? v) => _num(v).toInt();
String _str(Object? v) => v as String? ?? '';
DateTime _date(Object? v) => const PlainDateConverter().fromJson(v! as String);
DateTime? _dateOrNull(Object? v) => v == null ? null : _date(v);

/// One row of `revenue_report`.
class RevenueRow {
  RevenueRow.fromJson(Json j)
    : period = _date(j['period']),
      branchId = _str(j['branch_id']),
      branchName = _str(j['branch_name']),
      method = _str(j['method']),
      grossPaisa = _int(j['gross_paisa']),
      refundsPaisa = _int(j['refunds_paisa']),
      reversalsPaisa = _int(j['reversals_paisa']),
      netPaisa = _int(j['net_paisa']),
      txnCount = _int(j['txn_count']);

  final DateTime period;
  final String branchId;
  final String branchName;
  final String method;
  final int grossPaisa;
  final int refundsPaisa;
  final int reversalsPaisa;
  final int netPaisa;
  final int txnCount;
}

/// One row of `membership_movement`.
class MovementRow {
  MovementRow.fromJson(Json j)
    : period = _date(j['period']),
      branchId = _str(j['branch_id']),
      branchName = _str(j['branch_name']),
      newMembers = _int(j['new_members']),
      renewals = _int(j['renewals']),
      expiries = _int(j['expiries']),
      churned = _int(j['churned']);

  final DateTime period;
  final String branchId;
  final String branchName;
  final int newMembers;
  final int renewals;
  final int expiries;
  final int churned;
}

/// One row of `attendance_trend`.
class AttendanceTrendRow {
  AttendanceTrendRow.fromJson(Json j)
    : period = _date(j['period']),
      branchId = _str(j['branch_id']),
      branchName = _str(j['branch_name']),
      checkIns = _int(j['check_ins']),
      distinctMembers = _int(j['distinct_members']);

  final DateTime period;
  final String branchId;
  final String branchName;
  final int checkIns;
  final int distinctMembers;
}

/// One `attendance` row, as bare as the attendance report needs it.
class Visit {
  Visit.fromJson(Json j)
    : memberId = _str(j['member_id']),
      checkedInAt = DateTime.parse(j['checked_in_at'] as String).toUtc(),
      attendedOn = _date(j['attended_on']);

  final String memberId;
  final DateTime checkedInAt;
  final DateTime attendedOn;
}

/// One row of `plan_mix`. Its `share_pct` is of the whole scope and is not
/// shown: the screens compute each plan's share of its own branch.
class PlanMixRow {
  PlanMixRow.fromJson(Json j)
    : branchId = _str(j['branch_id']),
      branchName = _str(j['branch_name']),
      planId = _str(j['plan_id']),
      planName = _str(j['plan_name']),
      planKind = _str(j['plan_kind']),
      activeMemberships = _int(j['active_memberships']),
      revenuePaisa = _int(j['revenue_paisa']);

  final String branchId;
  final String branchName;
  final String planId;
  final String planName;
  final String planKind;
  final int activeMemberships;
  final int revenuePaisa;
}

/// One row of `absent_members`.
class AbsentRow {
  AbsentRow.fromJson(Json j)
    : memberId = _str(j['member_id']),
      memberCode = _str(j['member_code']),
      fullName = _str(j['full_name']),
      phone = _str(j['phone']),
      homeBranchName = _str(j['home_branch_name']),
      membershipEndDate = _dateOrNull(j['membership_end_date']),
      daysToExpiry = (j['days_to_expiry'] as num?)?.toInt(),
      duePaisa = _int(j['due_paisa']),
      lastSeenOn = _dateOrNull(j['last_seen_on']),
      daysAbsent = _int(j['days_absent']),
      everVisited = j['ever_visited'] as bool? ?? false,
      band = _str(j['band']);

  final String memberId;
  final String memberCode;
  final String fullName;
  final String phone;
  final String homeBranchName;
  final DateTime? membershipEndDate;
  final int? daysToExpiry;
  final int duePaisa;
  final DateTime? lastSeenOn;
  final int daysAbsent;
  final bool everVisited;
  final String band;
}

/// One row of `trainer_utilization`: one trainer at one branch.
class TrainerRow {
  TrainerRow.fromJson(Json j)
    : trainerId = _str(j['trainer_id']),
      trainerName = _str(j['trainer_name']),
      branchId = _str(j['branch_id']),
      branchName = _str(j['branch_name']),
      classesHeld = _int(j['classes_held']),
      classHours = _num(j['class_hours']),
      seatsAvailable = _int(j['seats_available']),
      seatsFilled = _int(j['seats_filled']),
      fillPct = _num(j['fill_pct']),
      attended = _int(j['attended']),
      noShows = _int(j['no_shows']),
      ptScheduled = _int(j['pt_scheduled']),
      ptCompleted = _int(j['pt_completed']),
      ptHours = _num(j['pt_hours']);

  final String trainerId;
  final String trainerName;
  final String branchId;
  final String branchName;
  final int classesHeld;
  final num classHours;
  final int seatsAvailable;
  final int seatsFilled;
  final num fillPct;
  final int attended;
  final int noShows;
  final int ptScheduled;
  final int ptCompleted;
  final num ptHours;
}

/// One person on a "contact today" list. Which fields are set depends on the
/// list.
class ContactPerson {
  ContactPerson.fromJson(Json j)
    : id = _str(j['id']),
      fullName = _str(j['full_name']),
      phone = j['phone'] as String?,
      endDate = _dateOrNull(j['end_date']),
      planName = _str(j['plan_name']),
      valuePaisa = _int(j['value_paisa']),
      lastSeenOn = _dateOrNull(j['last_seen_on']),
      daysAbsent = _int(j['days_absent']),
      hasCard = j['has_card'] as bool? ?? false,
      visitedOn = _dateOrNull(j['visited_on']),
      joinedOn = _dateOrNull(j['joined_on']),
      visits = _int(j['visits']),
      daysIn = _int(j['days_in']);

  final String id;
  final String fullName;
  final String? phone;
  final DateTime? endDate;
  final String planName;
  final int valuePaisa;
  final DateTime? lastSeenOn;
  final int daysAbsent;
  final bool hasCard;
  final DateTime? visitedOn;
  final DateTime? joinedOn;
  final int visits;
  final int daysIn;
}

/// A count and the first hundred people behind it.
class ContactGroup {
  ContactGroup.fromJson(Json j)
    : count = _int(j['count']),
      valuePaisa = _int(j['value_paisa']),
      total = _int(j['total']),
      rows = <ContactPerson>[
        for (final Object? row in (j['rows'] as List<dynamic>? ?? const []))
          ContactPerson.fromJson(Map<String, dynamic>.from(row! as Map)),
      ];

  final int count;
  final int valuePaisa;

  /// Only the joiners list: everyone who joined in the window.
  final int total;
  final List<ContactPerson> rows;
}

typedef WeekCollection = ({DateTime week, int paisa});
typedef MonthMovement = ({
  DateTime month,
  int newMembers,
  int renewals,
  int lost,
});

/// A check-in count by weekday (0 = Sunday) and hour, gym time.
typedef HeatCell = ({int dow, int hour, int visits});

/// What `reports_overview` returns.
class ReportsOverview {
  ReportsOverview.fromJson(Json j)
    : today = _date(j['today']),
      expiring = ContactGroup.fromJson(_map(j['expiring'])),
      lapsed = ContactGroup.fromJson(_map(j['lapsed'])),
      quiet = ContactGroup.fromJson(_map(j['quiet'])),
      enquiries = ContactGroup.fromJson(_map(j['enquiries'])),
      joiners = ContactGroup.fromJson(_map(j['joiners'])),
      duesCount = _int(_map(j['dues'])['count']),
      duesPaisa = _int(_map(j['dues'])['value_paisa']),
      activeMembers = _int(j['active_members']),
      monthCollectedPaisa = _int(_map(j['month'])['collected_paisa']),
      monthPreviousPaisa = _int(_map(j['month'])['previous_paisa']),
      weeklyCollections = <WeekCollection>[
        for (final Json row in _list(j['weekly_collections']))
          (week: _date(row['week']), paisa: _int(row['paisa'])),
      ],
      movement = <MonthMovement>[
        for (final Json row in _list(j['movement']))
          (
            month: _date(row['month']),
            newMembers: _int(row['new_members']),
            renewals: _int(row['renewals']),
            lost: _int(row['lost']),
          ),
      ],
      heatmap = <HeatCell>[
        for (final Json row in _list(j['heatmap']))
          (
            dow: _int(row['dow']),
            hour: _int(row['hour']),
            visits: _int(row['visits']),
          ),
      ],
      walkins = <String, int>{
        for (final MapEntry<String, dynamic> e in _map(j['walkins']).entries)
          e.key: _int(e.value),
      };

  static Json _map(Object? v) =>
      v == null ? <String, dynamic>{} : Map<String, dynamic>.from(v as Map);

  static List<Json> _list(Object? v) => <Json>[
    for (final Object? row in (v as List<dynamic>? ?? const []))
      Map<String, dynamic>.from(row! as Map),
  ];

  final DateTime today;
  final ContactGroup expiring;
  final ContactGroup lapsed;
  final ContactGroup quiet;
  final ContactGroup enquiries;
  final ContactGroup joiners;
  final int duesCount;
  final int duesPaisa;
  final int activeMembers;
  final int monthCollectedPaisa;
  final int monthPreviousPaisa;

  /// Twelve Monday-start weeks, oldest first; the last is still running.
  final List<WeekCollection> weeklyCollections;

  /// Up to six months, oldest first.
  final List<MonthMovement> movement;

  /// The last 60 days of check-ins.
  final List<HeatCell> heatmap;

  /// Walk-ins of the last 90 days by outcome.
  final Map<String, int> walkins;
}
