import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/app/router.dart';
import 'package:logfitness_flutter/data/auth/auth_repository.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/auth/auth_error_text.dart';

/// Shown when a session is authenticated but carries no claims and has no
/// linked staff row yet. Tries [AuthController.linkPrincipal] (which calls
/// `link_staff_account()`, as the console's `/auth/link` route does) exactly
/// once automatically, on first open -- an invited colleague should not have
/// to tap anything.
///
/// When there is no staff row for this email the account is not staff: the
/// controller signs it out and the router takes it to login, which says
/// [kStaffOnlyMessage]. After that one attempt the screen never loops on its
/// own, because a second automatic attempt cannot fix any outcome it shows.
class LinkScreen extends ConsumerStatefulWidget {
  const LinkScreen({super.key});

  @override
  ConsumerState<LinkScreen> createState() => _LinkScreenState();
}

class _LinkScreenState extends ConsumerState<LinkScreen> {
  bool _autoAttempted = false;
  bool _sentToLogin = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) => _attempt());
  }

  void _attempt() {
    if (_autoAttempted) return;
    _autoAttempted = true;
    ref.read(authControllerProvider.notifier).linkPrincipal();
  }

  void _retry() {
    ref.read(authControllerProvider.notifier).linkPrincipal();
  }

  void _backToLogin() {
    if (_sentToLogin) return;
    _sentToLogin = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(loginPath);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);

    const title =
        "You're signed in, but this account isn't connected to "
        'a gym yet.';

    Widget body;
    if (state.hasError) {
      body = _Message(
        title: "Something isn't working",
        detail: kGenericAuthErrorMessage,
        onRetry: _retry,
      );
    } else {
      final outcome = state.value;
      if (outcome == null || state.isLoading) {
        body = const _Message(
          title: title,
          detail: 'Checking your invitation...',
          loading: true,
        );
      } else {
        switch (outcome) {
          case LinkOutcomeLinked():
            body = const _Message(
              title: title,
              detail: "You're connected. Taking you in...",
              loading: true,
            );
          case LinkOutcomeNotLinked(:final reason):
            body = switch (reason) {
              // The controller has already signed this account out; the
              // router moves to login, which explains why.
              LinkFailure.noInvitation || LinkFailure.notAuthenticated => () {
                _backToLogin();
                return const _Message(
                  title: title,
                  detail: 'Taking you back to sign in...',
                  loading: true,
                );
              }(),
              LinkFailure.ambiguousInvitation => _Message(
                title: title,
                detail:
                    'This email is invited at more than one gym. Ask '
                    'the gym owner to fix this before you can continue.',
                onRetry: _retry,
              ),
              LinkFailure.unknown => _Message(
                title: title,
                detail: kGenericAuthErrorMessage,
                onRetry: _retry,
              ),
            };
        }
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Brand.spaceLg),
            child: body,
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.detail,
    this.loading = false,
    this.onRetry,
  });

  final String title;
  final String detail;
  final bool loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: Brand.spaceMd),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (loading) ...[
            const SizedBox(height: Brand.spaceLg),
            const CircularProgressIndicator(),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: Brand.spaceLg),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    );
  }
}
