import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'dart:async';
import 'dart:ui' as ui;
import '../constants/colors.dart';

class InteractiveFlowPanel extends StatefulWidget {
  final List<String> segments;
  final String side;
  final bool isRevealed;
  final bool isSideSelected;
  final Map<String, dynamic>? segmentStats;
  final int totalWinners;
  final Set<int> selectedIndices;
  final Function(int) onSentenceTap;
  final VoidCallback onPanelTap;

  const InteractiveFlowPanel({
    super.key,
    required this.segments,
    required this.side,
    required this.isRevealed,
    required this.isSideSelected,
    required this.selectedIndices,
    required this.onSentenceTap,
    required this.onPanelTap,
    this.segmentStats,
    this.totalWinners = 1,
  });

  @override
  State<InteractiveFlowPanel> createState() => _InteractiveFlowPanelState();
}

class _InteractiveFlowPanelState extends State<InteractiveFlowPanel> {
  OverlayEntry? _currentTooltip;
  int? _visibleTooltipIndex;
  int? _pendingHoverIndex;
  final LayerLink _layerLink = LayerLink();
  Timer? _debounceTimer;

  List<Rect>? _cachedRects;
  List<int>? _cachedRectIndices;
  double? _cachedLayoutWidth;
  int? _cachedSegmentsLength;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _removeTooltip(immediate: true);
    super.dispose();
  }

  void _removeTooltip({bool immediate = false}) {
    _debounceTimer?.cancel();
    
    final entry = _currentTooltip;
    _currentTooltip = null;
    _visibleTooltipIndex = null;
    _pendingHoverIndex = null;

    if (entry != null) {
      if (immediate) {
        if (entry.mounted) entry.remove();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (entry.mounted) entry.remove();
        });
      }
    }
  }

  void _showCustomTooltip(BuildContext context, String message, Offset position, int index) {
    if (_visibleTooltipIndex == index && _currentTooltip != null) return;
    
    if (_currentTooltip != null) {
       final oldEntry = _currentTooltip;
       _currentTooltip = null; 
       if (oldEntry?.mounted == true) oldEntry?.remove();
    }

    final overlay = Overlay.of(context);
    final newEntry = OverlayEntry(
      builder: (context) => _TooltipFadeIn(
        layerLink: _layerLink,
        position: position,
        message: message,
      ),
    );
    
    _currentTooltip = newEntry;
    _visibleTooltipIndex = index;
    overlay.insert(newEntry);
  }

  Paint _createRoundedBackgroundPaint(Color color) {
    return Paint()
      ..color = color.withOpacity(0.5)
      ..style = PaintingStyle.fill;
  }

  void _computeLayout(BuildContext context, double maxWidth, List<TextSpan> spans) {
    if (_cachedRects != null && 
        (_cachedLayoutWidth != null && (_cachedLayoutWidth! - maxWidth).abs() < 0.1) &&
        _cachedSegmentsLength == widget.segments.length) {
      return; 
    }

    _cachedLayoutWidth = maxWidth;
    _cachedSegmentsLength = widget.segments.length;
    _cachedRects = [];
    _cachedRectIndices = [];

    final textPainter = TextPainter(
      text: TextSpan(children: spans),
      textAlign: TextAlign.justify,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.of(context).textScaler,
      strutStyle: const StrutStyle(
        fontFamily: 'Courier',
        fontSize: 15,
        height: 1.8,
        forceStrutHeight: true,
      ),
    )..layout(maxWidth: maxWidth);

    int currentStart = 0;
    for (int i = 0; i < widget.segments.length; i++) {
      int len = widget.segments[i].length + 1; 
      int currentEnd = currentStart + len;
      
      final selection = TextSelection(baseOffset: currentStart, extentOffset: currentEnd);
      
      final boxes = textPainter.getBoxesForSelection(
        selection,
        boxHeightStyle: ui.BoxHeightStyle.strut, 
        boxWidthStyle: ui.BoxWidthStyle.max,     
      );
      
      for (var box in boxes) {
        final rect = box.toRect();
        final optimizedRect = Rect.fromLTRB(
          rect.left - 0.5,
          rect.top - 4.0,
          rect.right + 0.5,
          rect.bottom + 4.0 
        );
        
        _cachedRects!.add(optimizedRect);
        _cachedRectIndices!.add(i);
      }
      currentStart += len;
    }
  }

  @override
  Widget build(BuildContext context) {
    Set<int> topIndices = {};
    if (widget.isRevealed && widget.segmentStats != null) {
      var entries = widget.segmentStats!.entries.map((e) {
        return MapEntry(int.parse(e.key), e.value as int);
      }).toList();
      entries.sort((a, b) => b.value.compareTo(a.value));
      topIndices = entries.take(5).map((e) => e.key).toSet();
    }

    List<TextSpan> spans = widget.segments.asMap().entries.map((entry) {
      int index = entry.key;
      String text = entry.value;

      bool isSelectedByUser = widget.selectedIndices.contains(index);
      bool isTopSuspicious = widget.isRevealed && topIndices.contains(index);

      Color textColor = widget.isSideSelected ? Colors.white.withOpacity(0.9) : Colors.white24;
      Paint? backgroundPaint;
      FontWeight fontWeight = FontWeight.normal;

      if (widget.isRevealed) {
        if (isSelectedByUser && !isTopSuspicious) {
          textColor = kNeonAmber;
          fontWeight = FontWeight.w600;
        } else if (!isSelectedByUser && isTopSuspicious) {
          textColor = Colors.black.withOpacity(0.8);
          fontWeight = FontWeight.bold;
          backgroundPaint = _createRoundedBackgroundPaint(kNeonAmber.withOpacity(0.8));
        } else if (isSelectedByUser && isTopSuspicious) {
          textColor = kNeonAmber;
          fontWeight = FontWeight.bold;
          backgroundPaint = _createRoundedBackgroundPaint(kNeonAmber);
        }
      } else {
        if (widget.isSideSelected) {
          if (isSelectedByUser) {
            textColor = Colors.black;
            backgroundPaint = _createRoundedBackgroundPaint(kNeonAmber);
            fontWeight = FontWeight.bold;
          } else {
             textColor = Colors.white; 
          }
        } else {
          textColor = Colors.white24;
        }
      }

      return TextSpan(
        text: "$text ",
        style: TextStyle(
          color: textColor,
          background: backgroundPaint,
          fontWeight: fontWeight,
          fontSize: 15,
          fontFamily: 'Courier',
          height: 1.2,
        ),
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            _removeTooltip(immediate: true);
            if (!widget.isSideSelected && !widget.isRevealed) {
              widget.onPanelTap();
            } else if (widget.isRevealed) {
              widget.onPanelTap();
            } else {
              widget.onSentenceTap(index);
            }
          },
      );
    }).toList();

    return CompositedTransformTarget(
      link: _layerLink,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _computeLayout(context, constraints.maxWidth, spans);

          return MouseRegion(
            hitTestBehavior: HitTestBehavior.opaque,
            onExit: (_) => _removeTooltip(),
            onHover: (event) {
              if (!widget.isRevealed) return;
              if (_cachedRects == null) return;

              final Offset localOffset = event.localPosition;
              int? strictHoveredIndex;

              for (int i = 0; i < _cachedRects!.length; i++) {
                if (_cachedRects![i].contains(localOffset)) {
                  strictHoveredIndex = _cachedRectIndices![i];
                  break;
                }
              }

              if (strictHoveredIndex != _pendingHoverIndex) {
                _pendingHoverIndex = strictHoveredIndex;
                _debounceTimer?.cancel();

                if (_currentTooltip != null) {
                  _removeTooltip(immediate: true);
                }

                if (strictHoveredIndex != null && topIndices.contains(strictHoveredIndex)) {
                  _debounceTimer = Timer(const Duration(milliseconds: 300), () {
                    if (!mounted) return;
                    if (_pendingHoverIndex != strictHoveredIndex) return;

                    int voteCount = widget.segmentStats?['$strictHoveredIndex'] ?? 0;
                    double percentage = widget.totalWinners > 0 ? (voteCount / widget.totalWinners * 100) : 0;

                    _showCustomTooltip(
                      context,
                      "${percentage.toStringAsFixed(1)}% of Agents flagged this.",
                      localOffset,
                      strictHoveredIndex!,
                    );
                  });
                }
              }
            },
            child: GestureDetector(
              onTap: widget.onPanelTap,
              behavior: HitTestBehavior.translucent,
              child: Text.rich(
                TextSpan(children: spans),
                textAlign: TextAlign.justify,
                strutStyle: const StrutStyle(
                  fontFamily: 'Courier',
                  fontSize: 15,
                  height: 1.8,
                  forceStrutHeight: true,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TooltipFadeIn extends StatelessWidget {
  final LayerLink layerLink;
  final Offset position;
  final String message;

  const _TooltipFadeIn({required this.layerLink, required this.position, required this.message});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer( 
      ignoring: true, 
      child: CompositedTransformFollower(
        link: layerLink,
        showWhenUnlinked: false,
        offset: Offset(position.dx + 12, position.dy + 18),
        child: UnconstrainedBox(
          alignment: Alignment.topLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 200),
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, (1 - value) * 4),
                  child: child,
                ),
              );
            },
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: kNeonAmber.withOpacity(0.5), width: 0.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(color: kNeonAmber, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        fontFamily: 'Courier',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}