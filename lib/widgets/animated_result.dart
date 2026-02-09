import 'package:flutter/material.dart';

class AnimatedRate extends StatefulWidget {
  final String taskId;
  final double targetValue;
  final TextStyle style;

  const AnimatedRate({
    super.key,
    required this.taskId,
    required this.targetValue,
    required this.style,
  });

  @override
  State<AnimatedRate> createState() => _AnimatedRateState();
}

class _AnimatedRateState extends State<AnimatedRate> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  
  static final Set<String> _hasAnimatedInit = {};

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this, 
      duration: const Duration(milliseconds: 1500)
    );

    if (_hasAnimatedInit.contains(widget.taskId)) {
      _controller.value = 1.0; 
      _animation = ConstantTween(widget.targetValue).animate(_controller);
    } else {
      _animation = Tween<double>(begin: 0, end: widget.targetValue).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutExpo)
      );
      _controller.forward();
      _hasAnimatedInit.add(widget.taskId);
    }
  }

  @override
  void didUpdateWidget(AnimatedRate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetValue != widget.targetValue) {
      _animation = Tween<double>(
        begin: _animation.value,
        end: widget.targetValue
      ).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOut)
      );
      
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Text(
          "${_animation.value.toStringAsFixed(1)}%",
          style: widget.style,
        );
      },
    );
  }
}