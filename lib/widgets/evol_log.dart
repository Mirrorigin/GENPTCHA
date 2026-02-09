import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/colors.dart';

class EvolutionLogTerminal extends StatelessWidget {
  const EvolutionLogTerminal({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.black.withOpacity(0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTerminalHeader(),
          const SizedBox(height: 20),
          
          // Logs list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('System_Logs') 
                  .orderBy('date', descending: true) 
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text(">> CONNECTION_ERROR", style: TextStyle(color: kNeonRed, fontFamily: 'Courier'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: kNeonGreen));
                }

                final docs = snapshot.data!.docs;
                
                if (docs.isEmpty) {
                  return const Text(">> NO_LOGS_FOUND", style: TextStyle(color: Colors.white54, fontFamily: 'Courier'));
                }

                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (c, i) => Divider(color: kNeonBlue.withOpacity(0.1), height: 30),
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return _buildLogItem(data, index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalHeader() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: kNeonBlue.withOpacity(0.3)),
        color: kNeonBlue.withOpacity(0.05),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "/// SYS_EVOLUTION_LOG ///",
            style: TextStyle(color: kNeonBlue, fontFamily: 'Courier', fontWeight: FontWeight.bold, letterSpacing: 1),
          ),
          Row(
            children: [
              _buildBlinkingCursor(),
              const SizedBox(width: 8),
              const Text("LIVE_FEED", style: TextStyle(color: kNeonGreen, fontSize: 10, fontFamily: 'Courier')),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLogItem(Map<String, dynamic> log, int index) {
    String dateStr = "UNKNOWN";

    if (log['date'] is Timestamp) {
      DateTime dt = (log['date'] as Timestamp).toDate();
      dateStr = "${dt.year}-${dt.month.toString().padLeft(2,'0')}-${dt.day.toString().padLeft(2,'0')}";
    } else {
      dateStr = log['date']?.toString() ?? "UNKNOWN";
    }

    double opacity = index == 0 ? 1.0 : 0.6;
    Color statusColor = log['status'] == "UNSTABLE" ? kNeonRed : kNeonGreen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text("[$dateStr]", style: TextStyle(color: kNeonBlue.withOpacity(opacity), fontFamily: 'Courier', fontSize: 12)),
            const SizedBox(width: 10),
            Text(log['ver']!, style: TextStyle(color: Colors.white.withOpacity(opacity), fontFamily: 'Courier', fontWeight: FontWeight.bold, fontSize: 12)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(border: Border.all(color: statusColor.withOpacity(opacity))),
              child: Text(log['status']!, style: TextStyle(color: statusColor.withOpacity(opacity), fontSize: 9, fontFamily: 'Courier')),
            )
          ],
        ),
        const SizedBox(height: 8),
        Text(
          log['content'] ?? "",
          style: TextStyle(
            color: Colors.white.withOpacity(opacity * 0.9),
            fontFamily: 'Courier',
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildBlinkingCursor() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      builder: (context, value, child) {
        return Container(
          width: 8, height: 8,
          decoration: BoxDecoration(
            color: value > 0.5 ? kNeonGreen : Colors.transparent,
            shape: BoxShape.circle,
          ),
        );
      },
      onEnd: () {},
    );
  }
}