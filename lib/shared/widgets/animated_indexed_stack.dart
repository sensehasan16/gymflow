import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Membungkus [IndexedStack] dengan transisi fade + geser tipis 200 ms
/// setiap kali tab berubah tanpa menghapus state halaman di dalamnya.
class AnimatedIndexedStack extends StatefulWidget {
  const AnimatedIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<AnimatedIndexedStack> createState() => _AnimatedIndexedStackState();
}

class _AnimatedIndexedStackState extends State<AnimatedIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(
      index: widget.index,
      children: widget.children,
    );

    if (MediaQuery.disableAnimationsOf(context)) {
      return stack;
    }

    return stack
        .animate(controller: _controller, autoPlay: false)
        .fadeIn(duration: 200.ms, curve: Curves.easeOut)
        .slideY(begin: 0.03, end: 0, duration: 200.ms, curve: Curves.easeOut);
  }
}
