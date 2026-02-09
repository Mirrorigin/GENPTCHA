import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/local_storage.dart';

class OnboardingOverlay extends StatefulWidget {
  final VoidCallback onCompleted;

  const OnboardingOverlay({super.key, required this.onCompleted});

  @override
  State<OnboardingOverlay> createState() => _OnboardingOverlayState();
}

class _OnboardingOverlayState extends State<OnboardingOverlay> {
  final TextEditingController _controller = TextEditingController();
  bool _isTyping = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.95),
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "/// IDENTITY_PROTOCOL_INIT ///",
            style: TextStyle(color: kNeonGreen, fontFamily: 'Courier', letterSpacing: 2, fontSize: 12),
          ),
          const SizedBox(height: 20),
          const Text(
            "WELCOME, AGENT.",
            style: TextStyle(color: Colors.white, fontFamily: 'Courier', fontSize: 32, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text(
            "Your mission is to identify AI anomalies hidden within human communications.\n\n1. Analyze two text samples.\n2. Identify the AI source.\n3. Highlight suspicious segments (Optional).\n4. Tag detection reasoning (Optional).\n5. Execute Vote.",
            style: TextStyle(color: Colors.grey, fontFamily: 'Courier', fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 40),
          
          // Input
          TextField(
            controller: _controller,
            style: const TextStyle(color: kNeonBlue, fontFamily: 'Courier', fontSize: 24, fontWeight: FontWeight.bold),
            cursorColor: kNeonBlue,
            decoration: InputDecoration(
              labelText: "ENTER CODENAME",
              labelStyle: const TextStyle(color: Colors.white30, fontFamily: 'Courier'),
              enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white30)),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: kNeonBlue)),
            ),
            onChanged: (val) {
              setState(() => _isTyping = val.isNotEmpty);
            },
          ),
          const SizedBox(height: 40),

          Center(
            child: GestureDetector(
              onTap: () async {
                if (_controller.text.isNotEmpty) {
                  await LocalStorage().setAgentName(_controller.text);
                  widget.onCompleted();
                }
              },
              child: AnimatedOpacity(
                opacity: _isTyping ? 1.0 : 0.3,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  decoration: BoxDecoration(
                    border: Border.all(color: kNeonGreen),
                    color: kNeonGreen.withOpacity(0.1),
                  ),
                  child: const Text(
                    "ACCEPT_MISSION >>",
                    style: TextStyle(color: kNeonGreen, fontFamily: 'Courier', fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}