// The Cards destination: the printed stock, and who holds a card.
//
// Two tabs, one question each. "Stock" is by the number on the plastic -- what
// the desk is holding, and what to do to it. "In use" is by the member -- who
// has a card, which kind, and who has none. They are tabs rather than two menu
// entries because they are two views of the same cards, as the console's
// `ViewSwitch` has them, and because every destination costs a menu line.
//
// WHAT IS NOT HERE: numbering a new run of cards and the card designer. Both
// end in a print-shop PDF and stay on the web console; an owner or manager is
// told so on the Stock tab (`kPrintCardsHint`).
//
// KEEP-ALIVE, for the reason `messages_screen.dart` gives: `TabBarView`
// disposes the off-screen child, and each tab owns a search box, a scroll
// position and loaded pages that a glance at the other tab must not throw away.
//
// REFRESH ON OPEN. The shell keeps every visited destination mounted, so
// without this the lists would show what was true the first time the desk
// looked. A card can change without this screen -- a member's card revoked on
// their profile, a tap that links itself -- so arriving here re-reads both
// lists, as every list in the app does on open (global-constraints, "Polling,
// not realtime"). No timer: nothing here changes by itself.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/cards/card_holders_tab.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:logfitness_flutter/features/cards/card_lookups.dart';
import 'package:logfitness_flutter/features/cards/card_stock_tab.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';

/// The id this screen has in `staffDestinations`.
const String kCardsDestinationId = 'cards';

class CardsScreen extends ConsumerStatefulWidget {
  const CardsScreen({super.key});

  @override
  ConsumerState<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends ConsumerState<CardsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(activeStaffDestinationProvider, (
      String? previous,
      String next,
    ) {
      if (next == kCardsDestinationId && previous != kCardsDestinationId) {
        ref
          ..invalidate(cardStockListProvider)
          ..invalidate(cardHolderListProvider)
          ..invalidate(nextFreeCardNoProvider);
      }
    });

    return Scaffold(
      body: Column(
        children: <Widget>[
          TabBar(
            controller: _tabs,
            tabs: const <Widget>[
              Tab(key: ValueKey<String>('cards-tab-stock'), text: 'Stock'),
              Tab(key: ValueKey<String>('cards-tab-in-use'), text: 'In use'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: const <Widget>[
                _KeepAlive(child: CardStockTab()),
                _KeepAlive(child: CardHoldersTab()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `IndexedStack` semantics inside a `TabBarView`; see the file header.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
