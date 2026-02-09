import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'dart:math';
import '../constants/colors.dart';

class CyberDataRain extends StatelessWidget {
  final ConfettiController controller;

  const CyberDataRain({super.key, required this.controller});
  
  
  // High-speed Data Bit
  Path _drawDataBit(Size size) {
    final path = Path();
    path.addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    return path;
  }

  // Congrats Message: Full-width Data Storm
  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -20,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween, 
        children: List.generate(7, (index) {
          return ConfettiWidget(
            confettiController: controller,
            blastDirection: pi / 2,
            
            emissionFrequency: 0.05,
            numberOfParticles: 5,
            
            maxBlastForce: 4, 
            minBlastForce: 2,
            gravity: 0.5,
            
            shouldLoop: false,
            
            colors: const [
              kNeonGreen, 
              kNeonBlue, 
              Colors.white,
              Color(0xFF00FFCC)
            ],
            
            createParticlePath: _drawDataBit,
            
            minimumSize: const Size(3, 6), 
            maximumSize: const Size(6, 12),
          );
        }),
      ),
    );
  }
}