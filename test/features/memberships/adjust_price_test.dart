// "Adjust price": the mobile half of the console's re-pricing dialog
// (`member-action-panel.tsx` + `AdjustDiscountForm`), and the rules it states
// before the round trip.
//
// Three things matter and each has a test below:
//   * who is offered it, and for which invoice -- owner and manager only, never
//     a cancelled membership, a void invoice or one already at nothing;
//   * the two refusals the RPC would make are shown before the call, so the
//     button is disabled instead of waiting for `check_violation`;
//   * what reaches the RPC is the *discount* (subtotal minus the price typed),
//     because the plan's price and the invoice subtotal never move.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/data/memberships/membership.dart';
import 'package:logfitness_flutter/data/memberships/membership_rpc_results.dart';
import 'package:logfitness_flutter/data/documents/documents_repository.dart';
import 'package:logfitness_flutter/data/memberships/memberships_repository.dart';
import 'package:logfitness_flutter/data/payments/invoice.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/documents/document_service.dart';
import 'package:logfitness_flutter/features/memberships/adjust_price_dialog.dart';
import 'package:logfitness_flutter/features/memberships/membership_action_panel.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Member _member() => Member(
  id: 'member-1',
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  memberCode: 'M-0042',
  fullName: 'Anjali Shrestha',
  phone: '9800000000',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  createdAt: DateTime.utc(2026, 1, 4),
  updatedAt: DateTime.utc(2026, 1, 4),
);

Membership _membership({MembershipStatus status = MembershipStatus.active}) =>
    Membership(
      id: 'ms-1',
      orgId: 'org-1',
      branchId: 'branch-1',
      memberId: 'member-1',
      planId: 'plan-1',
      planName: 'Gym + Cardio',
      planType: PlanType.time,
      startDate: DateTime.utc(2026, 9, 1),
      endDate: DateTime.utc(2026, 10, 1),
      pricePaisa: 660000,
      discountPaisa: 0,
      signupFeePaisa: 0,
      status: status,
      frozenDays: 0,
      createdAt: DateTime.utc(2026, 9, 1),
      updatedAt: DateTime.utc(2026, 9, 1),
    );

/// The console's own example: Rs 6,600 agreed, Rs 6,000 renegotiated later.
Invoice _invoice({
  String membershipId = 'ms-1',
  int subtotalPaisa = 660000,
  int discountPaisa = 0,
  int paidPaisa = 0,
  InvoiceStatus status = InvoiceStatus.unpaid,
}) => Invoice(
  id: 'invoice-1',
  orgId: 'org-1',
  branchId: 'branch-1',
  memberId: 'member-1',
  membershipId: membershipId,
  invoiceNo: 'INV-0007',
  subtotalPaisa: subtotalPaisa,
  discountPaisa: discountPaisa,
  totalPaisa: subtotalPaisa - discountPaisa,
  paidPaisa: paidPaisa,
  duePaisa: subtotalPaisa - discountPaisa - paidPaisa,
  status: status,
  issuedOn: DateTime.utc(2026, 9, 1),
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
);

class _FakeMembershipsRepository implements MembershipsRepository {
  int calls = 0;
  Map<String, Object?> lastArgs = <String, Object?>{};
  Object? error;

  /// What the fake invoice owes after the call, so a test can say "nothing
  /// outstanding" without re-deriving the RPC's arithmetic.
  int paidPaisa = 0;

  @override
  Future<AdjustMembershipDiscountResult> adjustMembershipDiscount({
    required String membershipId,
    required int discountPaisa,
    required DiscountReason discountReason,
    String? discountNote,
    required String reason,
  }) async {
    calls++;
    lastArgs = <String, Object?>{
      'membershipId': membershipId,
      'discountPaisa': discountPaisa,
      'discountReason': discountReason,
      'discountNote': discountNote,
      'reason': reason,
    };
    if (error != null) {
      throw error!;
    }
    final int total = 660000 - discountPaisa;
    return AdjustMembershipDiscountResult(
      membershipId: membershipId,
      memberId: 'member-1',
      invoiceId: 'invoice-1',
      invoiceNo: 'INV-0007',
      subtotalPaisa: 660000,
      previousDiscountPaisa: 0,
      discountPaisa: discountPaisa,
      discountReason: discountReason,
      totalPaisa: total,
      paidPaisa: paidPaisa,
      duePaisa: total - paidPaisa,
      status: total == paidPaisa ? InvoiceStatus.paid : InvoiceStatus.unpaid,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// Nothing in these tests renders a document; the sheet only has to open.
class _FakeDocumentsRepository implements DocumentsRepository {
  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Widget _panelUnder(
  StaffRole role, {
  required _FakeMembershipsRepository repository,
  Membership? membership,
  List<Invoice>? invoices,
  VoidCallback? onChanged,
}) {
  return ProviderScope(
    overrides: [
      staffCapabilitiesProvider.overrideWithValue(capabilitiesFor(role)),
      writableBranchIdsProvider.overrideWithValue(null),
      membershipsRepositoryProvider.overrideWithValue(repository),
      documentActionsProvider.overrideWithValue(
        DocumentActions(
          repository: _FakeDocumentsRepository(),
          logoUrl: (String? _) => null,
        ),
      ),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MembershipActionPanel(
            member: _member(),
            membership: membership ?? _membership(),
            invoices: invoices ?? <Invoice>[_invoice()],
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
}

Future<void> _openDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(adjustPriceActionKey));
  await tester.pumpAndSettle();
}

Future<void> _pickDiscountReason(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(adjustPriceReasonPickerKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// The preset chips' text is also what the reason box shows once one is
/// tapped, so `find.text` would match twice; the chip itself is unambiguous.
Finder _preset(String label) => find.widgetWithText(ChoiceChip, label);

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1000, 3000);
    view.devicePixelRatio = 1;
  });

  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  group('AdjustPriceFigures', () {
    AdjustPriceFigures figures(
      String typed, {
      int discount = 0,
      int paid = 0,
    }) => AdjustPriceFigures(
      subtotalPaisa: 660000,
      currentDiscountPaisa: discount,
      paidPaisa: paid,
      typed: typed,
    );

    test('the discount is the subtotal minus the price typed', () {
      final f = figures('6000');

      expect(f.currentTotalPaisa, 660000);
      expect(f.nextTotalPaisa, 600000);
      // What goes to the RPC. The plan's price and the subtotal do not move.
      expect(f.discountPaisa, 60000);
      expect(f.moreOffPaisa, 60000);
      expect(f.canSubmit, isTrue);
    });

    test('a price already discounted counts only the extra', () {
      final f = figures('6000', discount: 10000);

      expect(f.currentTotalPaisa, 650000);
      expect(f.discountPaisa, 60000);
      expect(f.moreOffPaisa, 50000);
    });

    test('a price that is not lower is too high, including the same price', () {
      expect(figures('6600').tooHigh, isTrue);
      expect(figures('7000').tooHigh, isTrue);
      expect(figures('6500', discount: 10000).tooHigh, isTrue);
      expect(figures('6599').tooHigh, isFalse);
    });

    test('a price below what was collected is refused', () {
      final f = figures('2999', paid: 300000);

      expect(f.belowCollected, isTrue);
      expect(f.canSubmit, isFalse);
      // Exactly what was collected is allowed: it settles the invoice.
      expect(figures('3000', paid: 300000).belowCollected, isFalse);
      expect(figures('3000', paid: 300000).canSubmit, isTrue);
    });

    test('a blank or unreadable field is not a price of zero', () {
      expect(figures('').canSubmit, isFalse);
      expect(figures('  ').canSubmit, isFalse);
      expect(figures('1.2.3').canSubmit, isFalse);
      // A real zero is a real, if generous, price.
      expect(figures('0').canSubmit, isTrue);
    });

    test('paisa survive: 5999.50 is 599950 and not a double', () {
      final f = figures('5999.50');

      expect(f.nextTotalPaisa, 599950);
      expect(f.discountPaisa, 60050);
      expect(f.discountPaisa, isA<int>());
    });
  });

  group('who is offered Adjust price', () {
    testWidgets('an owner and a manager are, with the invoice in hand', (
      WidgetTester tester,
    ) async {
      for (final StaffRole role in <StaffRole>[
        StaffRole.owner,
        StaffRole.manager,
      ]) {
        await tester.pumpWidget(
          _panelUnder(role, repository: _FakeMembershipsRepository()),
        );

        expect(
          find.byKey(adjustPriceActionKey),
          findsOneWidget,
          reason: '$role',
        );
        expect(find.text('Adjust price'), findsOneWidget);
      }
    });

    testWidgets('a front desk and a trainer are not', (
      WidgetTester tester,
    ) async {
      // UX only: the RPC refuses them as well. Giving money back on a sale
      // already rung up sits with whoever answers for the branch's takings.
      for (final StaffRole role in <StaffRole>[
        StaffRole.frontDesk,
        StaffRole.trainer,
      ]) {
        await tester.pumpWidget(
          _panelUnder(role, repository: _FakeMembershipsRepository()),
        );

        expect(find.byKey(adjustPriceActionKey), findsNothing, reason: '$role');
      }
    });

    testWidgets('not without the membership\'s own invoice', (
      WidgetTester tester,
    ) async {
      final repository = _FakeMembershipsRepository();

      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: repository,
          invoices: const <Invoice>[],
        ),
      );
      expect(find.byKey(adjustPriceActionKey), findsNothing);

      // An invoice for some other membership is not this one's.
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: repository,
          invoices: <Invoice>[_invoice(membershipId: 'ms-0')],
        ),
      );
      expect(find.byKey(adjustPriceActionKey), findsNothing);
    });

    testWidgets(
      'not for a cancelled membership, a void invoice or a free one',
      (WidgetTester tester) async {
        final repository = _FakeMembershipsRepository();

        await tester.pumpWidget(
          _panelUnder(
            StaffRole.manager,
            repository: repository,
            membership: _membership(status: MembershipStatus.cancelled),
          ),
        );
        expect(find.byKey(adjustPriceActionKey), findsNothing);

        await tester.pumpWidget(
          _panelUnder(
            StaffRole.manager,
            repository: repository,
            invoices: <Invoice>[_invoice(status: InvoiceStatus.voided)],
          ),
        );
        expect(find.byKey(adjustPriceActionKey), findsNothing);

        // Discount already equals the subtotal: nothing left to take off.
        await tester.pumpWidget(
          _panelUnder(
            StaffRole.manager,
            repository: repository,
            invoices: <Invoice>[_invoice(discountPaisa: 660000)],
          ),
        );
        expect(find.byKey(adjustPriceActionKey), findsNothing);
      },
    );

    testWidgets('an expired membership can still be re-priced', (
      WidgetTester tester,
    ) async {
      // The console only excludes `cancelled`.
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
          membership: _membership(status: MembershipStatus.expired),
        ),
      );

      expect(find.byKey(adjustPriceActionKey), findsOneWidget);
    });
  });

  group('the dialog says what the console says', () {
    testWidgets('title, explanation and a prefilled current price', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
        ),
      );
      await _openDialog(tester);

      final Finder dialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: dialog, matching: find.text('Adjust price')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(
            'For a price agreed after the sale. The plan and what it was '
            'billed at do not change; the discount and the invoice total do, '
            'and the reason is recorded on the membership.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(adjustPriceFieldKey))
            .controller!
            .text,
        '6600',
      );
      expect(find.text('Billed at NPR 6,600.'), findsOneWidget);
      expect(
        find.text('This prints on the invoice, beside the amount saved.'),
        findsOneWidget,
      );
      // Nothing off yet, so the button names the unchanged price.
      expect(find.text('Set price to NPR 6,600'), findsOneWidget);
    });

    testWidgets('an existing discount is stated, and the extra counted', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
          invoices: <Invoice>[_invoice(discountPaisa: 10000)],
        ),
      );
      await _openDialog(tester);

      expect(
        find.text(
          'Billed at NPR 6,600, currently NPR 6,500 after NPR 100 off.',
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await tester.pump();

      expect(
        find.text(
          'Billed at NPR 6,600, currently NPR 6,500 after NPR 100 off. '
          'Taking NPR 500 more off.',
        ),
        findsOneWidget,
      );
      expect(find.text('Set price to NPR 6,000'), findsOneWidget);
    });

    testWidgets('a price that goes up is refused where it is typed', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '7000');
      await tester.pump();

      expect(
        find.text(
          'A price can only come down. Charging more is a new sale, not a '
          'correction.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(find.byKey(adjustPriceSubmitKey)).onPressed,
        isNull,
      );
    });

    testWidgets('a price below what was collected says to refund first', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
          invoices: <Invoice>[
            _invoice(paidPaisa: 300000, status: InvoiceStatus.partial),
          ],
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '2500');
      await tester.pump();

      expect(
        find.text(
          'NPR 3,000 has already been collected. Refund the difference first.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(find.byKey(adjustPriceSubmitKey)).onPressed,
        isNull,
      );

      // Exactly what was collected is fine: the bill settles.
      await tester.enterText(find.byKey(adjustPriceFieldKey), '3000');
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byKey(adjustPriceSubmitKey)).onPressed,
        isNotNull,
      );
    });

    testWidgets('an emptied field cannot be submitted as a price of zero', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '');
      await tester.pump();

      expect(
        tester.widget<FilledButton>(find.byKey(adjustPriceSubmitKey)).onPressed,
        isNull,
      );
    });
  });

  group('what the dialog needs before it sends anything', () {
    testWidgets('a discount reason is required', (WidgetTester tester) async {
      final repository = _FakeMembershipsRepository();
      await tester.pumpWidget(
        _panelUnder(StaffRole.manager, repository: repository),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await tester.enterText(
        find.byKey(adjustPriceReasonFieldKey),
        'Negotiated with the member',
      );
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(find.text('Choose a reason for the discount'), findsOneWidget);
      expect(repository.calls, 0);
    });

    testWidgets('"Other" needs a description, and only then does it ask', (
      WidgetTester tester,
    ) async {
      final repository = _FakeMembershipsRepository();
      await tester.pumpWidget(
        _panelUnder(StaffRole.manager, repository: repository),
      );
      await _openDialog(tester);

      expect(find.byKey(adjustPriceNoteFieldKey), findsNothing);

      await _pickDiscountReason(tester, 'Other');
      expect(find.byKey(adjustPriceNoteFieldKey), findsOneWidget);
      expect(find.text('Describe the reason'), findsOneWidget);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await tester.enterText(
        find.byKey(adjustPriceReasonFieldKey),
        'Negotiated with the member',
      );
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(find.text('Describe the discount reason'), findsOneWidget);
      expect(repository.calls, 0);

      // Changing to a reason that needs no words removes the box again.
      await _pickDiscountReason(tester, 'Student');
      expect(find.byKey(adjustPriceNoteFieldKey), findsNothing);
    });

    testWidgets('the reason for the change is required, three characters', (
      WidgetTester tester,
    ) async {
      final repository = _FakeMembershipsRepository();
      await tester.pumpWidget(
        _panelUnder(StaffRole.manager, repository: repository),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await _pickDiscountReason(tester, 'Student');
      await tester.enterText(find.byKey(adjustPriceReasonFieldKey), 'ok');
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(find.text('Say why the price is changing'), findsOneWidget);
      expect(repository.calls, 0);
    });

    testWidgets('a preset chip fills the reason, and a second tap clears it', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
        ),
      );
      await _openDialog(tester);

      String reasonText() => tester
          .widget<TextFormField>(find.byKey(adjustPriceReasonFieldKey))
          .controller!
          .text;

      for (final String preset in <String>[
        'Negotiated with the member',
        'Corrected an over-charge',
        'Matched a quoted price',
        'Manager approved',
      ]) {
        expect(_preset(preset), findsOneWidget);
      }

      await tester.tap(_preset('Matched a quoted price'));
      await tester.pump();
      expect(reasonText(), 'Matched a quoted price');

      await tester.tap(_preset('Matched a quoted price'));
      await tester.pump();
      expect(reasonText(), '');
    });
  });

  group('sending it', () {
    testWidgets('the RPC gets the discount, not the price typed', (
      WidgetTester tester,
    ) async {
      final repository = _FakeMembershipsRepository();
      int changed = 0;
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: repository,
          onChanged: () => changed++,
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await _pickDiscountReason(tester, 'Festival offer');
      await tester.tap(_preset('Negotiated with the member'));
      await tester.pump();
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(repository.calls, 1);
      expect(repository.lastArgs, <String, Object?>{
        'membershipId': 'ms-1',
        // 6,600 billed, 6,000 agreed: Rs 600 off, in paisa.
        'discountPaisa': 60000,
        'discountReason': DiscountReason.festival,
        'discountNote': null,
        'reason': 'Negotiated with the member',
      });
      // The host is told to re-read, so the invoice list and dues follow.
      expect(changed, 1);
      // And the dialog is gone.
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('success reads the invoice back and offers the printout', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await _pickDiscountReason(tester, 'Festival offer');
      await tester.tap(_preset('Manager approved'));
      await tester.pump();
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      // The console's sentence, from the numbers the RPC returned.
      expect(
        find.text('Invoice INV-0007 is now NPR 6,000. NPR 6,000 still due.'),
        findsOneWidget,
      );
      // "The corrected bill is the thing they should walk out with."
      expect(find.text('Print invoice'), findsOneWidget);
    });

    testWidgets('Print invoice opens the sheet for the corrected invoice', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: _FakeMembershipsRepository(),
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await _pickDiscountReason(tester, 'Festival offer');
      await tester.tap(_preset('Manager approved'));
      await tester.pump();
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Print invoice'));
      await tester.pumpAndSettle();

      // The sheet is for the invoice the RPC named, by number.
      expect(find.text('Invoice INV-0007'), findsOneWidget);
      expect(find.text('Share PDF'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);
    });

    testWidgets('an invoice that lands on paid says nothing is outstanding', (
      WidgetTester tester,
    ) async {
      final repository = _FakeMembershipsRepository()..paidPaisa = 600000;
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: repository,
          invoices: <Invoice>[
            _invoice(paidPaisa: 600000, status: InvoiceStatus.partial),
          ],
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await _pickDiscountReason(tester, 'Student');
      await tester.tap(_preset('Manager approved'));
      await tester.pump();
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(
        find.text('Invoice INV-0007 is now NPR 6,000. Nothing outstanding.'),
        findsOneWidget,
      );
    });

    testWidgets('"Other" sends its note, trimmed', (WidgetTester tester) async {
      final repository = _FakeMembershipsRepository();
      await tester.pumpWidget(
        _panelUnder(StaffRole.owner, repository: repository),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await _pickDiscountReason(tester, 'Other');
      await tester.enterText(
        find.byKey(adjustPriceNoteFieldKey),
        '  Agreed a week later  ',
      );
      await tester.tap(_preset('Manager approved'));
      await tester.pump();
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(repository.lastArgs['discountReason'], DiscountReason.other);
      expect(repository.lastArgs['discountNote'], 'Agreed a week later');
    });

    testWidgets('a refusal reaches the screen as a refusal', (
      WidgetTester tester,
    ) async {
      // The gate on the tile is UX only. A branch manager acting on another
      // branch's member gets `42501` from the RPC, and it must not read as
      // success, a crash, or "something went wrong".
      final repository = _FakeMembershipsRepository()
        ..error = const PostgrestException(
          message: 'Only an owner or the branch manager can change a price',
          code: '42501',
        );
      int changed = 0;
      await tester.pumpWidget(
        _panelUnder(
          StaffRole.manager,
          repository: repository,
          onChanged: () => changed++,
        ),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '6000');
      await _pickDiscountReason(tester, 'Student');
      await tester.tap(_preset('Manager approved'));
      await tester.pump();
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(repository.calls, 1);
      expect(find.byIcon(Icons.block), findsOneWidget);
      expect(
        find.textContaining('outside the branches or the role'),
        findsOneWidget,
      );
      // Nothing changed, so nothing is re-read as if it had.
      expect(changed, 0);
      expect(find.textContaining('is now'), findsNothing);
    });

    testWidgets('a rule the RPC enforces comes back in its own words', (
      WidgetTester tester,
    ) async {
      final repository = _FakeMembershipsRepository()
        ..error = const PostgrestException(
          message: 'A price can only come down; this one is already Rs 6000',
          code: '23514',
        );
      await tester.pumpWidget(
        _panelUnder(StaffRole.manager, repository: repository),
      );
      await _openDialog(tester);

      await tester.enterText(find.byKey(adjustPriceFieldKey), '5000');
      await _pickDiscountReason(tester, 'Student');
      await tester.tap(_preset('Manager approved'));
      await tester.pump();
      await tester.tap(find.byKey(adjustPriceSubmitKey));
      await tester.pumpAndSettle();

      expect(
        find.text('A price can only come down; this one is already Rs 6000'),
        findsOneWidget,
      );
    });
  });
}
