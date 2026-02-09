import 'package:cloud_firestore/cloud_firestore.dart';

class DuelService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// 提交投票：更新总票数、胜场数和标签计数
  Future<void> submitVote({
    required String taskId,
    required bool playerWon,        // 用户是否揪出了 AI
    required List<String> selectedTags, // 用户选的 Tag
    required List<int> highlightedIndices,  // ✅ 新增：用户高亮了哪些段落 (索引列表)
  }) async {
    final docRef = _db.collection('Duel_Tasks_Dev').doc(taskId);

    // 使用事务 (Transaction) 保证高并发安全
    return _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);

      if (!snapshot.exists) {
        throw Exception("Task $taskId does not exist!");
      }

      // 1. 读取当前数据
      final data = snapshot.data() as Map<String, dynamic>;
      // 如果 stats 不存在（虽然我们刚刷过，但为了安全），初始化为空 Map
      final stats = data['stats'] as Map<String, dynamic>? ?? {};

      int currentTotal = stats['total_votes'] ?? 0;
      int currentWins = stats['ai_spotted_count'] ?? 0;
      Map<String, dynamic> currentTags = stats['tag_counts'] ?? {};
      Map<String, dynamic> currentSegments = stats['segment_votes'] ?? {};        // ✅ 获取当前的段落统计 (Map<String, int>, key是段落索引, value是票数)

      // 2. 内存中计算新数据
      int newTotal = currentTotal + 1;
      int newWins = playerWon ? (currentWins + 1) : currentWins;

      // 更新标签计数
      if (playerWon) {
        for (var tag in selectedTags) {
          int tagCount = currentTags[tag] ?? 0;
          currentTags[tag] = tagCount + 1;
        }

        // ✅ 更新段落高亮统计 (只记录赢家的选择，防止脏数据)
        for (var index in highlightedIndices) {
          String key = index.toString(); // Firestore Map key 必须是 String
          currentSegments[key] = (currentSegments[key] ?? 0) + 1;
        }
      }

      // 3. 原子写入数据库
      transaction.update(docRef, {
        'stats': {
          'total_votes': newTotal,
          'ai_spotted_count': newWins,
          'tag_counts': currentTags,
          'segment_votes': currentSegments, // ✅ 保存回去
        }
      });
    });
  }
}