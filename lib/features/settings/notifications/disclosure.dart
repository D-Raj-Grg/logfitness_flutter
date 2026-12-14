// What the notification settings keep out of sight until asked: the longer
// explanations, and how their rows open.
import 'dart:async';

import 'package:flutter/material.dart';

import 'package:logfitness_flutter/features/common/motion.dart';

/// How a row here opens and closes: the app's motion, or none at all when the
/// phone asks for less of it.
AnimationStyle disclosureAnimation(BuildContext context) =>
    Motion.enabled(context)
    ? const AnimationStyle(
        duration: Motion.standard,
        reverseDuration: Motion.quick,
        curve: Motion.curve,
      )
    : AnimationStyle.noAnimation;

/// An explanation one tap away instead of a paragraph on the screen.
class InfoButton extends StatelessWidget {
  const InfoButton({required this.title, required this.message, super.key});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'About: $title',
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.info_outline, size: 20),
      onPressed: () => unawaited(
        showDialog<void>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text(title),
            scrollable: true,
            content: Text(message),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Got it'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
