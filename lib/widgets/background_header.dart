import 'package:flutter/material.dart';
import '../constants/colors.dart';

// Background
class CyberBackground extends StatelessWidget {
  const CyberBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Opacity(
        opacity: 0.05,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 20),
          itemBuilder: (_, __) => Container(decoration: BoxDecoration(border: Border.all(color: Colors.white))),
        ),
      ),
    );
  }
}

// Header
class CyberHeader extends StatelessWidget {
  final int currentIndex;
  final bool isRevealed;

  const CyberHeader({
    super.key,
    required this.currentIndex,
    required this.isRevealed,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Column(
          children: [
            Text(
              isRevealed ? "/// SYSTEM_ANALYSIS_COMPLETE ///" : "/// CASE_FILE_00${currentIndex + 1} ///",
              style: TextStyle(
                color: isRevealed ? kNeonGreen : kNeonBlue.withOpacity(0.7),
                fontFamily: 'Courier',
                letterSpacing: 3,
                fontWeight: FontWeight.bold,
                fontSize: 14
              ),
            ),
            const SizedBox(height: 5),
            Container(width: 50, height: 2, color: kNeonBlue.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}