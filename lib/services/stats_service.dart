import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StatsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  Future<void> updateStats(bool isCorrect) async {
    if (_uid == null) return;

    final userRef = _db.collection('users').doc(_uid);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);

      if (!snapshot.exists) {
        transaction.set(userRef, {
          'win_streak': isCorrect ? 1 : 0,
          'max_streak': isCorrect ? 1 : 0,
          'total_games': 1,
          'correct_count': isCorrect ? 1 : 0,
          'win_rate': isCorrect ? 100.0 : 0.0,
        });
      } else {
        Map<String, dynamic> data = snapshot.data() as Map<String, dynamic>;
        int streak = data['win_streak'] ?? 0;
        int max = data['max_streak'] ?? 0;
        int total = data['total_games'] ?? 0;
        int correct = data['correct_count'] ?? 0;

        if (isCorrect) {
          streak++;
          correct++;
          if (streak > max) max = streak;
        } else {
          streak = 0; // Streak broken
        }
        total++;

        transaction.update(userRef, {
          'win_streak': streak,
          'max_streak': max,
          'total_games': total,
          'correct_count': correct,
          'win_rate': (correct / total) * 100.0,
        });
      }
    });
  }
}