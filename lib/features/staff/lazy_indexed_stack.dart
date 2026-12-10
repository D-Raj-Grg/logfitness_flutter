// An IndexedStack that builds a child only once it has been shown, and keeps it
// from then on. Without it every screen fetches at launch.
//
// Each child needs a key: it is how a child is remembered when the list changes.
import 'package:flutter/widgets.dart';

class LazyIndexedStack extends StatefulWidget {
  const LazyIndexedStack({
    required this.index,
    required this.children,
    super.key,
  });

  final int index;
  final List<Widget> children;

  @override
  State<LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<LazyIndexedStack> {
  final Set<Key> _shown = <Key>{};

  @override
  Widget build(BuildContext context) {
    _shown.add(widget.children[widget.index].key!);
    return IndexedStack(
      index: widget.index,
      children: <Widget>[
        for (final Widget child in widget.children)
          _shown.contains(child.key) ? child : SizedBox.shrink(key: child.key),
      ],
    );
  }
}
