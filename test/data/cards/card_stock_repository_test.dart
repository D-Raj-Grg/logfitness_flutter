// No network. What is pinned here is what decides *what is sent*: the search
// expressions, the list filters, and the RPC argument maps. The parity target
// is `logfitness_saas/lib/db/card-stock.ts`; each assertion is written against
// it, so a drift in either client shows up as a failing test rather than as
// two clients that find a different card for the same words.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

void main() {
  group('cardStockSearchFilter', () {
    test('nothing to search for is no filter', () {
      expect(cardStockSearchFilter(null), isNull);
      expect(cardStockSearchFilter(''), isNull);
      expect(cardStockSearchFilter('   '), isNull);
      expect(cardStockSearchFilter('%,()'), isNull);
    });

    test(
      'digits are a printed number: exact, plus every number that starts so',
      () {
        expect(cardStockSearchFilter('4'), 'card_no.eq.4,card_no_text.like.4%');
        expect(
          cardStockSearchFilter('00'),
          'card_no.eq.0,card_no_text.like.00%',
        );
        expect(
          cardStockSearchFilter('0004'),
          'card_no.eq.4,card_no_text.like.0004%',
        );
      },
    );

    test('"NO." in front of the digits is read as the printed prefix', () {
      expect(
        cardStockSearchFilter('NO. 0004'),
        'card_no.eq.4,card_no_text.like.0004%',
      );
      expect(
        cardStockSearchFilter('no.4'),
        'card_no.eq.4,card_no_text.like.4%',
      );
    });

    test('anything else looks through holder, member code and chip UID', () {
      expect(
        cardStockSearchFilter('Sita'),
        'holder_name.ilike.%Sita%,member_code.ilike.Sita%',
        reason:
            'one hex character is too short to mean a UID, so no UID clause',
      );
    });

    test('a term with two or more hex characters also tries the chip UID', () {
      expect(
        cardStockSearchFilter('04:a3'),
        'holder_name.ilike.%04:a3%,member_code.ilike.04:a3%,'
        'card_uid.ilike.04A3%',
      );
    });

    test('strips the characters that are `or` syntax', () {
      expect(
        cardStockSearchFilter('Ram (Sr)'),
        startsWith('holder_name.ilike.%Ram  Sr%,member_code.ilike.Ram  Sr%'),
      );
    });
  });

  group('cardHolderSearchFilter', () {
    test('nothing to search for is no filter', () {
      expect(cardHolderSearchFilter(''), isNull);
      expect(cardHolderSearchFilter(' %_ '), isNull);
    });

    test('name, member code and phone', () {
      expect(
        cardHolderSearchFilter('Sita'),
        'full_name.ilike.%Sita%,member_code.ilike.Sita%,phone.ilike.%Sita%',
      );
    });

    test('a short run of digits also matches the printed number, padded', () {
      expect(
        cardHolderSearchFilter('4'),
        'full_name.ilike.%4%,member_code.ilike.4%,phone.ilike.%4%,'
        'card_no_text.like.0004%',
      );
      expect(
        cardHolderSearchFilter('no. 12'),
        endsWith(',card_no_text.like.0012%'),
      );
    });

    test('a term made only of hex characters also matches the chip UID', () {
      expect(cardHolderSearchFilter('04A3'), contains(',card_uid.ilike.04A3%'));
      // "Sita" is not all hex, so it is not read as a UID prefix.
      expect(cardHolderSearchFilter('Sita'), isNot(contains('card_uid')));
    });
  });

  group('CardStockFilter', () {
    test('wire names match the console\'s CARD_STOCK_FILTERS', () {
      expect(
        CardStockFilter.values.map((CardStockFilter f) => f.name),
        <String>['all', 'assigned', 'free', 'unlinked', 'lost', 'retired'],
      );
    });
  });

  group('CardHolderFilter', () {
    test('wire names match the console\'s CARD_HOLDER_FILTERS', () {
      expect(
        CardHolderFilter.values.map((CardHolderFilter f) => f.name),
        <String>['all', 'old', 'printed', 'none'],
      );
    });
  });

  group('RPC arguments', () {
    test('link_card_stock_uid sends the number and the chip', () {
      expect(
        linkCardStockUidParams(cardNo: 4, cardUid: '04A31B2C'),
        <String, dynamic>{'p_card_no': 4, 'p_card_uid': '04A31B2C'},
      );
    });

    test('assign_card_stock_to_member leaves p_card_uid out when not given', () {
      expect(
        assignCardStockParams(memberId: 'm-1', cardNo: 4),
        <String, dynamic>{
          'p_member_id': 'm-1',
          'p_card_no': 4,
          'p_replace': false,
        },
      );
      // A blank UID is "not given" too, as the console's `cardUid ? ... : {}`.
      expect(
        assignCardStockParams(memberId: 'm-1', cardNo: 4, cardUid: ''),
        isNot(contains('p_card_uid')),
      );
    });

    test('assign_card_stock_to_member sends the chip and the replace flag', () {
      expect(
        assignCardStockParams(
          memberId: 'm-1',
          cardNo: 4,
          cardUid: '04A31B2C',
          replace: true,
        ),
        <String, dynamic>{
          'p_member_id': 'm-1',
          'p_card_no': 4,
          'p_card_uid': '04A31B2C',
          'p_replace': true,
        },
      );
    });

    test('set_card_stock_status sends the enum by its wire value', () {
      expect(
        setCardStockStatusParams(
          cardNo: 4,
          status: CardStockStatus.lost,
          reason: 'Not returned at leaving',
        ),
        <String, dynamic>{
          'p_card_no': 4,
          'p_status': 'lost',
          'p_reason': 'Not returned at leaving',
        },
      );
    });

    test('set_card_stock_status omits an empty reason (found again)', () {
      expect(
        setCardStockStatusParams(cardNo: 4, status: CardStockStatus.free),
        <String, dynamic>{'p_card_no': 4, 'p_status': 'free'},
      );
      expect(
        setCardStockStatusParams(
          cardNo: 4,
          status: CardStockStatus.free,
          reason: '',
        ),
        isNot(contains('p_reason')),
      );
    });
  });
}
