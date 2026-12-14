// The call log, newest first.
//
// Mirrors `components/phone/calls-list.tsx` and the Calls tab of
// `app/(app)/phone/page.tsx`. The SIM cannot answer a call, so each row is a
// ring: who, when, how long it rang, and two things to do about it -- ring
// back, and text.
//
// Opening the tab marks every call seen (`PhoneCalls`), and the calls that were
// new when it opened stay highlighted until the reader leaves, so the screen
// does not un-highlight the thing it was opened to show.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/phone/phone_inbox_controller.dart';
import 'package:logfitness_flutter/features/phone/thread_screen.dart';
import 'package:logfitness_flutter/features/phone/widgets/call_tile.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_dial.dart';

class CallsTab extends ConsumerStatefulWidget {
  const CallsTab({super.key});

  @override
  ConsumerState<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends ConsumerState<CallsTab> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    // Fetch before the list actually ends, so a scroll does not stop dead
    // waiting for a round trip. `loadMore` is a no-op when there is nothing
    // more or a fetch is running.
    // Not on its own after "too many requests".
    final failure = ref.read(phoneCallsProvider).value?.appendFailure;
    if (failure?.kind != FailureKind.rateLimited &&
        _scroll.position.maxScrollExtent - _scroll.position.pixels < 400) {
      ref.read(phoneCallsProvider.notifier).loadMore();
    }
  }

  Future<void> _refresh() async {
    final failure = await ref.read(phoneCallsProvider.notifier).refresh();
    if (failure != null && mounted) showFailureSnackBar(context, failure);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PhoneCallsState> calls = ref.watch(phoneCallsProvider);

    // A page that would not load has to be said out loud: a list that silently
    // stops growing is indistinguishable from one that has ended.
    ref.listen<AsyncValue<PhoneCallsState>>(phoneCallsProvider, (
      AsyncValue<PhoneCallsState>? previous,
      AsyncValue<PhoneCallsState> next,
    ) {
      final failure = next.value?.appendFailure;
      if (failure != null && failure != previous?.value?.appendFailure) {
        showFailureSnackBar(
          context,
          failure,
          onRetry: failure.isRefusal
              ? null
              : () => ref.read(phoneCallsProvider.notifier).loadMore(),
        );
      }
    });

    return AsyncValueView<PhoneCallsState>(
      skeleton: const SkeletonRows(leading: 36),
      value: calls,
      onRetry: () => ref.invalidate(phoneCallsProvider),
      data: (PhoneCallsState state) => RefreshIndicator(
        onRefresh: _refresh,
        child: state.rows.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const <Widget>[
                  // Not "set forwarding in Settings", as the console says:
                  // forwarding is set on the console, not in this app.
                  EmptyView(
                    icon: Icons.phone_missed_outlined,
                    message:
                        'No calls yet. Calls to the gym SIM show here. The SIM '
                        "can't answer; call forwarding is set on the web "
                        'console.',
                  ),
                ],
              )
            : ListView.separated(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: state.rows.length + (state.loadingMore ? 1 : 0),
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (BuildContext context, int index) {
                  if (index >= state.rows.length) {
                    return const Padding(
                      padding: EdgeInsets.all(Brand.spaceMd),
                      child: Center(
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  final SimCall call = state.rows[index];
                  final String? number = call.fromMsisdn;
                  // The console's own test: digits, +, * and #.
                  final bool dialable =
                      number != null && RegExp(r'^[+\d*#]+$').hasMatch(number);
                  return CallTile(
                    call: call,
                    isNew: state.isNew(call),
                    onCallBack: !dialable
                        ? null
                        : () => dialPhone(
                            context,
                            isNepaliMobile(number) ? '+977$number' : number,
                          ),
                    onMessage: !isNepaliMobile(number)
                        ? null
                        : () => openPhoneThread(context, number!),
                  );
                },
              ),
      ),
    );
  }
}
