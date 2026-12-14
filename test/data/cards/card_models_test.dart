// The card models against the shape PostgREST actually sends, and the rule that
// matters most about them: an unrecognised value fails loudly, and the secret
// a card's balance link is signed with is never read.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

Map<String, dynamic> _overviewRow({
  String effectiveStatus = 'assigned',
  String? holderKind = 'member',
}) => <String, dynamic>{
  'id': '9d4a0000-0000-4000-8000-000000000004',
  'org_id': 'org-1',
  'card_no': 4,
  'card_no_text': '0004',
  'card_uid': '04A31B2C',
  'status': 'free',
  'status_reason': null,
  'batch_id': 'batch-1',
  'design_id': null,
  'created_by': 'staff-1',
  'created_at': '2026-11-08T10:00:00+00:00',
  'updated_at': '2026-11-09T06:00:00+00:00',
  'holder_kind': holderKind,
  'effective_status': effectiveStatus,
  'member_id': 'm-1',
  'member_code': 'M00012',
  'holder_name': 'Sita Rai',
  'assigned_at': '2026-11-09T06:00:00+00:00',
};

void main() {
  group('CardStockOverview', () {
    test('maps a card in a member\'s hand', () {
      final CardStockOverview row = CardStockOverview.fromJson(_overviewRow());

      expect(row.cardNo, 4);
      expect(row.cardNoText, '0004');
      expect(row.cardUid, '04A31B2C');
      expect(row.hasChip, isTrue);
      expect(row.isAssigned, isTrue);
      expect(row.holderKind, CardStockHolderKind.member);
      expect(row.holderName, 'Sita Rai');
      expect(row.memberCode, 'M00012');
      // The stored status is still `free`: assignment is derived, never stored.
      expect(row.status, CardStockStatus.free);
    });

    test('maps a numbered card nobody has tapped yet', () {
      final CardStockOverview row = CardStockOverview.fromJson(
        _overviewRow(effectiveStatus: 'free', holderKind: null)
          ..['card_uid'] = null
          ..['member_id'] = null
          ..['member_code'] = null
          ..['holder_name'] = null
          ..['assigned_at'] = null,
      );

      expect(row.hasChip, isFalse);
      expect(row.isAssigned, isFalse);
      expect(row.holderKind, isNull);
      expect(row.effectiveStatus, CardStockEffectiveStatus.free);
    });

    test('an effective status this build does not know fails loudly', () {
      // CLAUDE.md: Dart enum values must match Postgres exactly, and a value
      // the server learned first is a bug to see, not a row to hide.
      expect(
        () =>
            CardStockOverview.fromJson(_overviewRow(effectiveStatus: 'stolen')),
        throwsA(anything),
      );
    });

    test('a stored status of "assigned" is not a stored status', () {
      expect(
        () =>
            CardStockOverview.fromJson(_overviewRow()..['status'] = 'assigned'),
        throwsA(anything),
      );
    });
  });

  group('CardStock', () {
    test(
      'maps the table row an RPC returns, and never reads the QR secret',
      () {
        final CardStock row = CardStock.fromJson(<String, dynamic>{
          'id': 'stock-4',
          'org_id': 'org-1',
          'card_no': 4,
          'qr_token': '0004_deadbeef',
          'card_uid': '04A31B2C',
          'status': 'lost',
          'status_reason': 'Not returned at leaving',
          'batch_id': null,
          'design_id': null,
          'created_by': null,
          'created_at': '2026-11-08T10:00:00+00:00',
          'updated_at': '2026-11-09T06:00:00+00:00',
        });

        expect(row.status, CardStockStatus.lost);
        expect(row.statusReason, 'Not returned at leaving');
        // The model has no field for it, so it cannot be logged or rendered.
        expect(row.toJson().containsKey('qr_token'), isFalse);
      },
    );
  });

  group('CardHolder', () {
    Map<String, dynamic> row(String kind) => <String, dynamic>{
      'member_id': 'm-1',
      'org_id': 'org-1',
      'home_branch_id': 'branch-1',
      'full_name': 'Sita Rai',
      'member_code': 'M00012',
      'phone': '9800000001',
      'member_status': 'active',
      'card_uid': kind == 'none' ? null : '04A31B2C',
      'card_since': kind == 'none' ? null : '2026-11-09T06:00:00+00:00',
      'card_no': kind == 'printed' ? 4 : null,
      'card_no_text': kind == 'printed' ? '0004' : null,
      'card_kind': kind,
    };

    test('maps the three kinds of holder', () {
      expect(
        CardHolder.fromJson(row('printed')).cardKind,
        CardHolderKind.printed,
      );
      expect(CardHolder.fromJson(row('printed')).cardNo, 4);
      expect(CardHolder.fromJson(row('old')).cardKind, CardHolderKind.old);
      expect(CardHolder.fromJson(row('old')).cardNo, isNull);
      final CardHolder none = CardHolder.fromJson(row('none'));
      expect(none.cardKind, CardHolderKind.none);
      expect(none.cardUid, isNull);
      expect(none.cardSince, isNull);
    });

    test('a kind this build does not know fails loudly', () {
      expect(() => CardHolder.fromJson(row('borrowed')), throwsA(anything));
    });
  });
}
