// These lists exist to be phoned through.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';

class CallButton extends StatelessWidget {
  const CallButton(this.phone, {super.key});

  final String phone;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.call_outlined),
    tooltip: 'Call $phone',
    onPressed: () async {
      final bool opened = await launchUrl(
        Uri(scheme: 'tel', path: phone),
      ).catchError((Object _) => false);
      if (!opened && context.mounted) {
        showFailureSnackBar(
          context,
          AppFailure(FailureKind.unknown, 'Could not start a call to $phone.'),
        );
      }
    },
  );
}
