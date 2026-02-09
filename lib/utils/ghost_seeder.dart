import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> seedGhostData() async {
  final collection = FirebaseFirestore.instance.collection('Duel_Tasks_Dev');
  final snapshot = await collection.get();

  print("Ghost data generating... Total ${snapshot.docs.length} docs!");

  for (var doc in snapshot.docs) {
    final random = Random();
    int total = 50 + random.nextInt(200); 
    int wins = (total * (0.4 + random.nextDouble() * 0.4)).toInt(); 

    Map<String, int> tags = {
      'LOGIC_FAIL': random.nextInt(20),
      'SOULLESS': random.nextInt(50),
      'ROBOTIC': random.nextInt(30),
      'FLUFF': random.nextInt(15),
      'CLICHÉ': random.nextInt(25),
      'PREACHY': random.nextInt(10),
    };

    await doc.reference.set({
      'stats': {
        'total_votes': total,
        'ai_spotted_count': wins,
        'tag_counts': tags,
      }
    }, SetOptions(merge: true));
  }
}