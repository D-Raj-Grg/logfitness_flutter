// The words the cards screen uses, in one place.
//
// Every string here is copied from the console: `STATUS_OPTIONS` in
// `components/cards/card-stock-search.tsx`, `HOLDER_OPTIONS` in
// `app/(app)/cards/page.tsx`, `STATUS_BADGE` in
// `components/cards/card-stock-table.tsx` and the cell copy in
// `card-holders-table.tsx`. A manager reading the console and a desk reading
// the phone are discussing the same card, and "Free, no chip yet" must mean one
// thing on both.
import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';

/// The label on a printed-stock filter chip.
String cardStockFilterLabel(CardStockFilter filter) => switch (filter) {
  CardStockFilter.all => 'All cards',
  CardStockFilter.assigned => 'Assigned',
  CardStockFilter.free => 'Free',
  CardStockFilter.unlinked => 'Free, no chip yet',
  CardStockFilter.lost => 'Lost',
  CardStockFilter.retired => 'Retired',
};

/// The label on a cards-in-use filter chip.
String cardHolderFilterLabel(CardHolderFilter filter) => switch (filter) {
  CardHolderFilter.all => 'Everyone',
  CardHolderFilter.old => 'Old card, no number',
  CardHolderFilter.printed => 'Printed card',
  CardHolderFilter.none => 'No card yet',
};

/// The badge on a printed card.
String cardStockStatusLabel(CardStockEffectiveStatus status) =>
    switch (status) {
      CardStockEffectiveStatus.assigned => 'Assigned',
      CardStockEffectiveStatus.free => 'Free',
      CardStockEffectiveStatus.lost => 'Lost',
      CardStockEffectiveStatus.retired => 'Retired',
    };

/// What a card holder's row says of the card, when it is not a printed number.
String cardHolderKindLabel(CardHolderKind kind) => switch (kind) {
  CardHolderKind.printed => 'Printed card',
  CardHolderKind.old => 'Old card, no number',
  CardHolderKind.none => 'No card yet',
};

/// The hint under the search box on each list. The console's placeholders.
const String kCardStockSearchHint =
    'Card number, holder, member code, or chip UID';
const String kCardHolderSearchHint =
    'Member name, code, phone, card number, or chip UID';

/// Shown to an owner or manager, who are the people who number a new run.
/// Numbering and the designer end in a print-shop PDF, so they stay on the
/// desktop (TASKS.md, "2.0 parity programme").
const String kPrintCardsHint = 'Print new cards from the web console';

/// One line on what a printed card is doing, for the sheet that is about to
/// hand it to somebody: "free · chip linked", "held by Sita (M00012)",
/// "marked lost". Mirrors the `summary` the console's `lookupCardStock` builds.
String cardStockSummary(CardStockOverview row) {
  switch (row.effectiveStatus) {
    case CardStockEffectiveStatus.assigned:
      if (row.holderKind == CardStockHolderKind.staff) {
        return 'held by a staff member';
      }
      final String code = row.memberCode == null ? '' : ' (${row.memberCode})';
      return 'held by ${row.holderName ?? 'a member'}$code';
    case CardStockEffectiveStatus.free:
      return row.hasChip ? 'free · chip linked' : 'free · no chip yet';
    case CardStockEffectiveStatus.lost:
    case CardStockEffectiveStatus.retired:
      return 'marked ${row.effectiveStatus.name}';
  }
}
