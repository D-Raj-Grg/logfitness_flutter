// Report rows as the database sends them.
import 'package:logfitness_flutter/data/payments/payment_rpc_results.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';

RevenueRow revenueRow(
  String period,
  String method, {
  int gross = 0,
  int refunds = 0,
  int reversals = 0,
}) => RevenueRow.fromJson(<String, dynamic>{
  'period': period,
  'branch_id': 'b1',
  'branch_name': 'Main',
  'method': method,
  'gross_paisa': gross,
  'refunds_paisa': refunds,
  'reversals_paisa': reversals,
  'net_paisa': gross - refunds - reversals,
  'txn_count': 1,
});

MovementRow movementRow(
  String period, {
  int fresh = 0,
  int renewals = 0,
  int expiries = 0,
  int churned = 0,
}) => MovementRow.fromJson(<String, dynamic>{
  'period': period,
  'branch_id': 'b1',
  'branch_name': 'Main',
  'new_members': fresh,
  'renewals': renewals,
  'expiries': expiries,
  'churned': churned,
});

Visit visit(String member, String at, String on) =>
    Visit.fromJson(<String, dynamic>{
      'member_id': member,
      'checked_in_at': at,
      'attended_on': on,
    });

AttendanceTrendRow trendRow(
  String period,
  String branch,
  int checkIns,
  int members,
) => AttendanceTrendRow.fromJson(<String, dynamic>{
  'period': period,
  'branch_id': branch,
  'branch_name': branch,
  'check_ins': checkIns,
  'distinct_members': members,
});

PlanMixRow planRow(
  String branch,
  String name,
  String planId, {
  required int active,
  required int value,
}) => PlanMixRow.fromJson(<String, dynamic>{
  'branch_id': branch,
  'branch_name': branch,
  'plan_id': planId,
  'plan_name': name,
  'plan_kind': 'duration',
  'active_memberships': active,
  'revenue_paisa': value,
});

AbsentRow absentRow(
  String band, {
  int due = 0,
  int? toExpiry,
  bool visited = true,
}) => AbsentRow.fromJson(<String, dynamic>{
  'member_id': 'm-$band-$toExpiry',
  'member_code': 'M1',
  'full_name': 'Ram',
  'phone': '9800000000',
  'home_branch_name': 'Main',
  'membership_end_date': null,
  'days_to_expiry': toExpiry,
  'due_paisa': due,
  'last_seen_on': visited ? '2026-11-01' : null,
  'days_absent': 40,
  'ever_visited': visited,
  'band': band,
});

TrainerRow trainerRow(
  String id,
  String name, {
  num classHours = 0,
  num ptHours = 0,
  int filled = 0,
  int seats = 0,
}) => TrainerRow.fromJson(<String, dynamic>{
  'trainer_id': id,
  'trainer_name': name,
  'branch_id': 'b1',
  'branch_name': 'Main',
  'class_hours': classHours,
  'pt_hours': ptHours,
  'seats_filled': filled,
  'seats_available': seats,
});

ArrearsRow arrearsRow(String bucket, int due) => ArrearsRow(
  memberId: 'm-$bucket',
  memberCode: 'M1',
  fullName: 'Ram',
  phone: '9800000000',
  homeBranchId: 'b1',
  homeBranchName: 'Main',
  duePaisa: due,
  bucket: bucket,
);

Map<String, dynamic> overviewJson() {
  const Map<String, dynamic> person = <String, dynamic>{
    'id': 'p1',
    'full_name': 'Sita',
    'phone': '9800000001',
  };
  return <String, dynamic>{
    'today': '2026-12-11',
    'expiring': <String, dynamic>{
      'count': 1,
      'value_paisa': 200000,
      'rows': <dynamic>[
        <String, dynamic>{
          ...person,
          'end_date': '2026-12-14',
          'plan_name': 'Monthly',
          'value_paisa': 200000,
        },
      ],
    },
    'lapsed': <String, dynamic>{
      'count': 0,
      'value_paisa': 0,
      'rows': <dynamic>[],
    },
    'quiet': <String, dynamic>{'count': 0, 'rows': <dynamic>[]},
    'enquiries': <String, dynamic>{
      'count': 1,
      'rows': <dynamic>[
        <String, dynamic>{...person, 'visited_on': '2026-12-01'},
      ],
    },
    'joiners': <String, dynamic>{'total': 4, 'count': 0, 'rows': <dynamic>[]},
    'dues': <String, dynamic>{'count': 2, 'value_paisa': 150000},
    'active_members': 81,
    'month': <String, dynamic>{
      'collected_paisa': 500000,
      'previous_paisa': 400000,
    },
    'weekly_collections': <dynamic>[
      <String, dynamic>{'week': '2026-11-30', 'paisa': 100000},
      <String, dynamic>{'week': '2026-12-07', 'paisa': 50000},
    ],
    'movement': <dynamic>[
      <String, dynamic>{
        'month': '2026-12-01',
        'new_members': 3,
        'renewals': 2,
        'lost': 1,
      },
    ],
    'heatmap': <dynamic>[
      <String, dynamic>{'dow': 1, 'hour': 6, 'visits': 12},
    ],
    'walkins': <String, dynamic>{'new': 1, 'converted': 1},
  };
}
