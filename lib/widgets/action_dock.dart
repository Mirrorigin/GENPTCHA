import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/tags.dart';

class DuelActionDock extends StatelessWidget {
  final String? selectedSide;
  final Set<String> selectedTags;
  final Animation<double> pulseAnimation;

  final Function(String tagLabel) onTagToggle;
  final VoidCallback onSubmit;

  const DuelActionDock({
    super.key,
    required this.selectedSide,
    required this.selectedTags,
    required this.pulseAnimation,
    required this.onTagToggle,
    required this.onSubmit,
  });

  Widget build(BuildContext context) {
    bool canSubmit = selectedSide != null;

    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20, bottom: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min, 
        mainAxisAlignment: MainAxisAlignment.end, 
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutQuart,
            alignment: Alignment.bottomCenter,
            child: canSubmit
                ? Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(20),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: kCyberBlack.withOpacity(0.95),
                      border: Border.all(color: kNeonGreen.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.8), blurRadius: 20, offset: const Offset(0, 5))
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(">> ANOMALY_SOURCE_DETECTED <<", 
                          style: TextStyle(color: kNeonGreen, fontFamily: 'Courier', fontSize: 10, letterSpacing: 1)),
                        const SizedBox(height: 15),
                        Wrap(
                          spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
                          children: kTagOptions.map((tag) => _buildTagChip(tag)).toList(),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Control Strip
          GestureDetector(
            onTap: canSubmit ? onSubmit : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300), 
              curve: Curves.easeOut,
              height: 56,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: canSubmit ? kNeonGreen : const Color(0xFF0F0F0F),
                border: Border.all(
                  color: canSubmit ? kNeonGreen : Colors.white12, 
                  width: 1.5
                ),
                
                borderRadius: BorderRadius.circular(4),
                
                boxShadow: canSubmit ? [
                  BoxShadow(color: kNeonGreen.withOpacity(0.6), blurRadius: 20, spreadRadius: 1)
                ] : [],
              ),
              child: AnimatedBuilder(
                animation: pulseAnimation,
                builder: (context, child) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        canSubmit ? ">> EXECUTE_PROTOCOL <<" : "AWAITING_DATA_STREAM...",
                        style: TextStyle(
                          color: canSubmit ? Colors.black : Colors.white54, 
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Courier',
                          fontSize: 16,
                          letterSpacing: canSubmit ? 2 : 1,
                        ),
                      ),
                      
                      const SizedBox(width: 8),
                      
                      Opacity(
                        opacity: pulseAnimation.value > 0.5 ? 1 : 0,
                        child: Container(
                          width: 10, 
                          height: 18, 
                          color: canSubmit ? Colors.black : Colors.white24
                        ),
                      )
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagChip(Map<String, dynamic> tag) {
    bool isSelected = selectedTags.contains(tag['label']);
    return FilterChip(
      label: Text(tag['label']),
      avatar: Text(tag['icon']),
      selected: isSelected,
      onSelected: (bool value) {
        onTagToggle(tag['label']);
      },
      backgroundColor: Colors.black,
      selectedColor: kNeonBlue.withOpacity(0.2),
      labelStyle: TextStyle(
        color: isSelected ? kNeonBlue : Colors.grey,
        fontFamily: 'Courier',
        fontWeight: FontWeight.bold,
        fontSize: 12
      ),
      checkmarkColor: kNeonBlue,
      shape: BeveledRectangleBorder(
        side: BorderSide(color: isSelected ? kNeonBlue : Colors.white24),
        borderRadius: BorderRadius.circular(4)
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }
}

class DuelNextLevelBar extends StatelessWidget {
  final bool isLastCase;
  final bool playerWon;
  final Animation<double> pulseAnimation;
  final VoidCallback onJump;

  const DuelNextLevelBar({
    super.key,
    required this.isLastCase,
    required this.playerWon,
    required this.pulseAnimation,
    required this.onJump,
  });

  @override
  Widget build(BuildContext context) {
    String buttonText;
    Color themeColor;
    VoidCallback? onTapAction;
    bool showCursor = true;

    if (isLastCase) {
      buttonText = "/// SYSTEM OFFLINE: WAIT FOR UPDATES ///";
      onTapAction = null;
      themeColor = Colors.grey;
      showCursor = false;
    } else {
      buttonText = ">> JUMP TO LATEST MISSION <<";
      onTapAction = () => onJump();
      themeColor = playerWon ? kNeonGreen : kNeonRed;
      showCursor = true;
    }

    return Container(
      margin: const EdgeInsets.only(top: 40, left: 20, right: 20, bottom: 40),
      height: 56, 
      width: double.infinity,
      child: GestureDetector(
        onTap: onTapAction,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: onTapAction == null ? Colors.white10 : themeColor.withOpacity(0.15),
            border: Border.all(color: onTapAction == null ? Colors.white24 : themeColor, width: 1.5),
            borderRadius: BorderRadius.circular(4),
            boxShadow: onTapAction == null ? [] : [
              BoxShadow(color: themeColor.withOpacity(0.2), blurRadius: 15, spreadRadius: 0)
            ],
          ),
          alignment: Alignment.center,
          child: AnimatedBuilder(
            animation: pulseAnimation,
            builder: (context, child) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    buttonText,
                    style: TextStyle(
                      color: onTapAction == null ? Colors.grey : themeColor, 
                      fontSize: 14,
                      fontWeight: FontWeight.bold, 
                      fontFamily: 'Courier', 
                      letterSpacing: 2,
                      shadows: onTapAction == null ? [] : [Shadow(color: themeColor.withOpacity(0.8), blurRadius: 8)]
                    )
                  ),
                  if (showCursor) ...[
                      const SizedBox(width: 10),
                      Opacity(
                        opacity: pulseAnimation.value > 0.5 ? 1 : 0,
                        child: Container(width: 8, height: 16, color: themeColor),
                      )
                  ]
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}