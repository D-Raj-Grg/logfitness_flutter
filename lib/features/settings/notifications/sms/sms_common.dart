// Small pieces the SIM sending widgets share.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/common/motion.dart';

/// Whether anybody can see [context]: the app is in the foreground, nothing is
/// pushed over its screen and it is not on a tab or list position that is only
/// being kept alive. For timer callbacks.
bool smsOnScreen(BuildContext context) {
  final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
  if (state != null && state != AppLifecycleState.resumed) return false;
  // A kept-alive tab keeps ticking, so its render parent is the thing to ask.
  for (
    RenderObject? node = context.findRenderObject();
    node != null;
    node = node.parent
  ) {
    final ParentData? data = node.parentData;
    if (data is KeepAliveParentDataMixin && data.keptAlive) return false;
  }
  return TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
}

void smsToast(ScaffoldMessengerState messenger, String message) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Color smsWarningColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.amber.shade300
    : Colors.amber.shade900;

Future<bool> smsConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey<String>('sms-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// The long explanation, behind an info button rather than on the screen.
class SmsInfoButton extends StatelessWidget {
  const SmsInfoButton({required this.title, required this.body, super.key});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.info_outline, size: 20),
    tooltip: 'About: $title',
    onPressed: () => showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
}

/// A one-line header that opens [child]. The child is built on first opening
/// and then kept, so closing it never drops a half-typed value.
class SmsCollapsible extends StatefulWidget {
  const SmsCollapsible({
    required this.title,
    required this.open,
    required this.onToggle,
    required this.child,
    super.key,
  });

  final String title;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;

  @override
  State<SmsCollapsible> createState() => _SmsCollapsibleState();
}

class _SmsCollapsibleState extends State<SmsCollapsible> {
  late bool _built = widget.open;

  @override
  Widget build(BuildContext context) {
    _built = _built || widget.open;
    final Widget content = _built
        ? ExcludeFocus(
            excluding: !widget.open,
            child: Visibility(
              visible: widget.open,
              maintainState: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: Brand.spaceSm),
                child: widget.child,
              ),
            ),
          )
        : const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          button: true,
          expanded: widget.open,
          child: InkWell(
            borderRadius: BorderRadius.circular(Brand.radiusSmall),
            onTap: widget.onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  AnimatedRotation(
                    turns: widget.open ? 0.5 : 0,
                    duration: Motion.enabled(context)
                        ? Motion.standard
                        : Duration.zero,
                    curve: Motion.curve,
                    child: const Icon(Icons.expand_more),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (Motion.enabled(context))
          AnimatedSize(
            duration: Motion.standard,
            curve: Motion.curve,
            alignment: Alignment.topLeft,
            child: content,
          )
        else
          content,
      ],
    );
  }
}
