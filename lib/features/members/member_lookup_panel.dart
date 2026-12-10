// The widget end of the Phase 1 chain: it talks to the controller and never
// to `supabase`. A widget that builds a PostgREST query is a review failure
// (PLANNING.md §6).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/members/member_labels.dart';
import 'package:logfitness_flutter/features/members/member_lookup_controller.dart';
import 'package:logfitness_flutter/features/members/member_search.dart';

/// Digits of a phone number worth searching for as they are typed.
const int _minPhoneDigits = 3;

class MemberLookupPanel extends ConsumerStatefulWidget {
  const MemberLookupPanel({super.key});

  @override
  ConsumerState<MemberLookupPanel> createState() => _MemberLookupPanelState();
}

class _MemberLookupPanelState extends ConsumerState<MemberLookupPanel> {
  final SearchDebounce _debounce = SearchDebounce();

  /// The term on its way, and so also which kind of empty to name.
  String _term = '';

  @override
  void dispose() {
    _debounce.cancel();
    super.dispose();
  }

  void _onTyped(String value) {
    final String term = liveSearchTerm(value, minLength: _minPhoneDigits);
    setState(() => _term = term);
    _debounce.run(term, (String sent) {
      ref.read(memberLookupProvider.notifier).search(sent);
      setState(() {});
    });
  }

  void _submit(String value) {
    _debounce.cancel();
    setState(() => _term = value.trim());
    ref.read(memberLookupProvider.notifier).search(_term);
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(memberLookupProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            labelText: 'Find member by phone',
            hintText: '98########',
          ),
          onChanged: _onTyped,
          onSubmitted: _submit,
        ),
        const SizedBox(height: 16),
        if (_debounce.isPending || results.isLoading)
          const SkeletonRows(count: 3, horizontalPadding: 0)
        else
          // Routed through AsyncValueView so a `42501` arrives as a refusal
          // with its own treatment rather than as a Dart `toString()` in a
          // Text widget.
          AsyncValueView<List<Member>>(
            value: results,
            isEmpty: (List<Member> members) => members.isEmpty,
            emptyMessage: _term.isEmpty
                ? 'Type at least $_minPhoneDigits digits of a phone number.'
                : 'No member has that phone number.',
            onRetry: () => ref.read(memberLookupProvider.notifier).retry(),
            data: (List<Member> members) => Column(
              children: <Widget>[
                for (final Member member in members)
                  ListTile(
                    title: Text(member.fullName),
                    subtitle: Text(member.phone),
                    // The label, not `status.wire`: a Postgres enum value is
                    // not what a person at a counter calls it. See
                    // `member_labels.dart`.
                    trailing: Text(memberStatusText(member.status)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
