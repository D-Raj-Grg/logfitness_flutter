// One "contact today" list from the overview: who, their number, and why.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/reports/absent_report_screen.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/widgets/call_button.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_widgets.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/visitors/visitor_detail_screen.dart';

class ContactListScreen extends ConsumerWidget {
  const ContactListScreen({required this.list, super.key});

  final ContactList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Set<StaffCapability> can = ref.watch(staffCapabilitiesProvider);
    final bool walkIns = list.kind == ContactKind.enquiries;
    // `members.view` and `visitors.view`, as the console's links.
    final bool canOpen = can.contains(
      walkIns ? StaffCapability.walkInSignup : StaffCapability.lookUpMember,
    );

    final List<Widget> children = <Widget>[
      SectionTitle(list.title, description: list.action),
      if (list.kind == ContactKind.quiet)
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: reportGutter,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AbsentReportScreen(),
                ),
              ),
              child: const Text('Full absent report'),
            ),
          ),
        ),
      if (list.rows.isEmpty) ReportEmpty(list.empty),
      for (final ContactRow row in list.rows)
        ReportRow(
          title: row.name,
          details: <String>[row.phone ?? 'No phone', row.detail],
          trailing: row.phone == null ? null : CallButton(row.phone!),
          onTap: !canOpen
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => walkIns
                        ? VisitorDetailScreen(visitorId: row.id)
                        : MemberDetailScreen(memberId: row.id),
                  ),
                ),
        ),
      if (list.rows.isNotEmpty && list.count > list.rows.length)
        Padding(
          padding: reportGutter.copyWith(top: 12),
          child: Text('Showing ${list.rows.length} of ${list.count}.'),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Contact today')),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 32),
          itemCount: children.length,
          itemBuilder: (_, int i) => children[i],
        ),
      ),
    );
  }
}
