import 'package:cloud_firestore/cloud_firestore.dart';

class DuelTask {
  final String docId;
  final List<String> leftSegments;
  final List<String> rightSegments;
  final bool isLeftHuman; 
  final Map<String, dynamic> meta;
  final Map<String, dynamic> stats;

  DuelTask._internal({
    required this.docId,
    required this.leftSegments,
    required this.rightSegments,
    required this.isLeftHuman,
    required this.meta,
    required this.stats,
  });

  factory DuelTask.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    List<String> human = List<String>.from(data['segments_human']);
    List<String> ai = List<String>.from(data['segments_ai']);

    bool humanIsOnLeft = data['isLeftHuman'] ?? true;

    Map<String, dynamic> safeStats = {};
    if (data['stats'] != null && data['stats'] is Map) {
      safeStats = data['stats'] as Map<String, dynamic>;
    } else {
      safeStats = {
        'total_votes': 0,
        'ai_spotted_count': 0,
        'tag_counts': {},
      };
    }

    return DuelTask._internal(
      docId: doc.id,
      isLeftHuman: humanIsOnLeft,
      leftSegments: humanIsOnLeft ? human : ai,
      rightSegments: humanIsOnLeft ? ai : human,
      meta: data['meta'] ?? {},
      stats: safeStats,
    );
  }

  // Helper function
  bool isUserWinner(String? userChoice) {
    if (userChoice == null) return false;
    return (userChoice == "Left" && !isLeftHuman) || (userChoice == "Right" && isLeftHuman);
  }
}