import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static final LocalStorage _instance = LocalStorage._internal();
  factory LocalStorage() => _instance;
  LocalStorage._internal();

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // User Identity
  String? get agentName => _prefs.getString('agent_name');
  
  Future<void> setAgentName(String name) async {
    await _prefs.setString('agent_name', name);
  }

  bool get isRegistered => agentName != null;

  // Personal WinRate
  int get totalPlays => _prefs.getInt('total_plays') ?? 0;
  int get totalWins => _prefs.getInt('total_wins') ?? 0;

  double get winRate {
    if (totalPlays == 0) return 0.0;
    return (totalWins / totalPlays * 100);
  }

  Future<void> recordGameResult({required bool isWin}) async {
    int plays = totalPlays + 1;
    int wins = totalWins + (isWin ? 1 : 0);
    await _prefs.setInt('total_plays', plays);
    await _prefs.setInt('total_wins', wins);
  }

  // Only one valid vote for one case per user
  List<String> get votedTaskIds => _prefs.getStringList('voted_tasks') ?? [];

  bool hasVoted(String taskId) {
    return votedTaskIds.contains(taskId);
  }

  Future<void> markTaskAsVoted(String taskId) async {
    List<String> list = votedTaskIds;
    if (!list.contains(taskId)) {
      list.add(taskId);
      await _prefs.setStringList('voted_tasks', list);
    }
  }

  Future<void> saveUserChoice(String taskId, String side) async {
    await _prefs.setString('choice_$taskId', side); // Saved user's choice
    await markTaskAsVoted(taskId);
  }

  String? getUserChoice(String taskId) {
    return _prefs.getString('choice_$taskId');
  }

  // Save highlighted segments for voted cases
  Future<void> saveUserHighlights(String taskId, Set<int> indices) async {
    List<String> list = indices.map((e) => e.toString()).toList();
    await _prefs.setStringList('highlights_$taskId', list);
  }

  // Read highlighted segments
  Set<int> getUserHighlights(String taskId) {
    List<String>? list = _prefs.getStringList('highlights_$taskId');
    if (list == null) return {};
    return list.map((e) => int.parse(e)).toSet();
  }
}