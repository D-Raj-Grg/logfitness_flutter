// Phase 1 placeholder controller. It exists to prove the widget -> controller
// -> repository -> supabase chain end to end (PLANNING.md §6); the real member
// search lands in Phase 5.
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';

part 'member_lookup_controller.g.dart';

@riverpod
class MemberLookup extends _$MemberLookup {
  /// Nothing is searched until the counter types a phone number, so the
  /// initial state is an empty result rather than a loading spinner.
  @override
  Future<List<Member>> build() async => const <Member>[];

  /// Counts questions, so an answer to anything but the latest is dropped.
  int _latest = 0;

  /// The term the state is about.
  String _asked = '';

  Future<void> search(String phone) async {
    final String term = phone.trim();
    if (term.isEmpty) {
      _latest++;
      _asked = '';
      state = const AsyncValue<List<Member>>.data(<Member>[]);
      return;
    }
    // The same question again is only worth asking if it failed.
    if (term == _asked && !state.hasError) return;

    final int request = ++_latest;
    _asked = term;
    state = const AsyncValue<List<Member>>.loading();
    final AsyncValue<List<Member>> answer = await AsyncValue.guard(
      () => ref.read(membersRepositoryProvider).searchByPhone(term),
    );
    if (request == _latest) state = answer;
  }

  Future<void> retry() => search(_asked);
}
