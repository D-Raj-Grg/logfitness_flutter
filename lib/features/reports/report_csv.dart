// The report exports: the same columns, values and file names as the console's
// `app/api/reports/[report]/csv`, built from the rows already on screen and
// handed to the system share sheet.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:logfitness_flutter/data/payments/payment_rpc_results.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';

/// A report as rows of cells, the first being the headings.
typedef CsvTable = List<List<Object?>>;

/// The console's `toCsv`. A leading =, +, - or @ is prefixed with a quote, so
/// a name cannot become a formula in Excel; `\r\n` because Excel reads it.
String toCsv(CsvTable table) {
  String cell(Object? value) {
    if (value == null) return '';
    final String raw = '$value';
    final String guarded = RegExp('^[=+\\-@\t\r]').hasMatch(raw)
        ? "'$raw"
        : raw;
    return '"${guarded.replaceAll('"', '""')}"';
  }

  return table.map((List<Object?> row) => row.map(cell).join(',')).join('\r\n');
}

/// `report-all-from-to-to.csv`; "branch" when one branch is selected.
String csvFileName(
  String report, {
  required bool oneBranch,
  required DateTime from,
  required DateTime to,
}) =>
    '$report-${oneBranch ? 'branch' : 'all'}-'
    '${plainDateToWire(from)}-to-${plainDateToWire(to)}.csv';

/// The file name of a report with no period of its own: the console stamps it
/// with the default 30 days.
String csvUndatedFileName(
  String report, {
  required bool oneBranch,
  required DateTime today,
}) {
  final ReportPeriod period = ReportPeriod.resolve(today);
  return csvFileName(
    report,
    oneBranch: oneBranch,
    from: period.from,
    to: period.to,
  );
}

String? _day(DateTime? value) => value == null ? null : plainDateToWire(value);

CsvTable revenueCsv(List<RevenueRow> rows) => <List<Object?>>[
  <String>[
    'Period',
    'Branch',
    'Method',
    'Gross',
    'Refunds',
    'Reversals',
    'Net',
    'Transactions',
  ],
  for (final RevenueRow r in rows)
    <Object?>[
      _day(r.period),
      r.branchName,
      r.method,
      formatMoney(r.grossPaisa),
      formatMoney(r.refundsPaisa),
      formatMoney(r.reversalsPaisa),
      formatMoney(r.netPaisa),
      r.txnCount,
    ],
];

CsvTable movementCsv(List<MovementRow> rows) => <List<Object?>>[
  <String>['Period', 'Branch', 'New', 'Renewals', 'Expiries', 'Churned'],
  for (final MovementRow r in rows)
    <Object?>[
      _day(r.period),
      r.branchName,
      r.newMembers,
      r.renewals,
      r.expiries,
      r.churned,
    ],
];

CsvTable attendanceCsv(List<AttendanceTrendRow> rows) => <List<Object?>>[
  <String>['Period', 'Branch', 'Check-ins', 'Distinct members'],
  for (final AttendanceTrendRow r in rows)
    <Object?>[_day(r.period), r.branchName, r.checkIns, r.distinctMembers],
];

CsvTable trainersCsv(List<TrainerRow> rows) => <List<Object?>>[
  <String>[
    'Trainer',
    'Branch',
    'Classes',
    'Class hours',
    'Seats available',
    'Seats filled',
    'Fill %',
    'Attended',
    'No-shows',
    'PT scheduled',
    'PT completed',
    'PT hours',
  ],
  for (final TrainerRow r in rows)
    <Object?>[
      r.trainerName,
      r.branchName,
      r.classesHeld,
      plainNumber(r.classHours),
      r.seatsAvailable,
      r.seatsFilled,
      plainNumber(r.fillPct),
      r.attended,
      r.noShows,
      r.ptScheduled,
      r.ptCompleted,
      plainNumber(r.ptHours),
    ],
];

CsvTable plansCsv(List<PlanMixRow> rows) {
  final Map<String, int> totals = <String, int>{};
  for (final PlanMixRow r in rows) {
    totals[r.branchId] = (totals[r.branchId] ?? 0) + r.activeMemberships;
  }
  return <List<Object?>>[
    <String>[
      'Branch',
      'Plan',
      'Kind',
      'Active memberships',
      'Value after discount',
      'Share',
    ],
    for (final PlanMixRow r in rows)
      <Object?>[
        r.branchName,
        r.planName,
        r.planKind,
        r.activeMemberships,
        formatMoney(r.revenuePaisa),
        totals[r.branchId] == 0
            ? ''
            : '${(r.activeMemberships / totals[r.branchId]! * 100).toStringAsFixed(1)}%',
      ],
  ];
}

CsvTable absentCsv(List<AbsentRow> rows) => <List<Object?>>[
  <String>[
    'Member code',
    'Name',
    'Phone',
    'Branch',
    'Last seen on',
    'Ever visited',
    'Days absent',
    'Band',
    'Due',
    'Membership end date',
    'Days to expiry',
  ],
  for (final AbsentRow r in rows)
    <Object?>[
      r.memberCode,
      r.fullName,
      r.phone,
      r.homeBranchName,
      _day(r.lastSeenOn),
      r.everVisited,
      r.daysAbsent,
      r.band,
      formatMoney(r.duePaisa),
      _day(r.membershipEndDate),
      r.daysToExpiry,
    ],
];

CsvTable arrearsCsv(List<ArrearsRow> rows) => <List<Object?>>[
  <String>[
    'Member code',
    'Name',
    'Phone',
    'Branch',
    'Due',
    'Oldest due on',
    'Age (days)',
    'Bucket',
  ],
  for (final ArrearsRow r in rows)
    <Object?>[
      r.memberCode,
      r.fullName,
      r.phone,
      r.homeBranchName,
      formatMoney(r.duePaisa),
      _day(r.oldestDueOn),
      r.ageDays,
      r.bucket,
    ],
];

typedef CsvSharer =
    Future<void> Function(String fileName, String content, Rect? origin);

/// Writes the file to the temp directory and opens the share sheet. A test
/// overrides it.
final Provider<CsvSharer> csvSharerProvider = Provider<CsvSharer>(
  (Ref ref) => (String fileName, String content, Rect? origin) async {
    final Directory dir = await getTemporaryDirectory();
    final File file = File('${dir.path}/$fileName');
    await file.writeAsBytes(utf8.encode(content), flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
        subject: fileName,
        sharePositionOrigin: origin,
      ),
    );
  },
);

/// The app bar's "Export CSV". Disabled until the report has loaded.
class CsvButton extends ConsumerWidget {
  const CsvButton({required this.export, super.key});

  /// What to write, or null while there is nothing to export yet.
  final ({String fileName, CsvTable Function() table})? export;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = export;
    return IconButton(
      key: const ValueKey<String>('report-csv'),
      icon: const Icon(Icons.ios_share),
      tooltip: 'Export CSV',
      onPressed: file == null
          ? null
          : () async {
              // iPad hangs the share sheet off the button.
              final RenderObject? box = context.findRenderObject();
              final Rect? origin = box is RenderBox
                  ? box.localToGlobal(Offset.zero) & box.size
                  : null;
              try {
                await ref.read(csvSharerProvider)(
                  file.fileName,
                  toCsv(file.table()),
                  origin,
                );
              } catch (error) {
                if (context.mounted) {
                  showFailureSnackBar(
                    context,
                    AppFailure(
                      FailureKind.unknown,
                      'Could not export the CSV file.',
                    ),
                  );
                }
              }
            },
    );
  }
}
