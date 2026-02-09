import 'package:flutter/material.dart';
import 'animated_result.dart';
import 'flow_panel.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/colors.dart';
import '../models/duel_task.dart';
import './radar_chart.dart';

class CyberCard extends StatelessWidget {
  final DuelTask task;
  final String side;
  final bool isHuman;
  final bool isRevealed;
  final bool isFocused;
  final bool isExpanded;
  final bool playerWon;
  final Set<int> selectedIndices;
  final Function(int) onSentenceTap;
  final VoidCallback onPanelTap;
  final VoidCallback onToggleExpand;

  const CyberCard({
    super.key, required this.task, required this.side, required this.isHuman,
    required this.isRevealed, required this.isFocused, required this.isExpanded,
    required this.playerWon, required this.selectedIndices, required this.onSentenceTap, 
    required this.onPanelTap, required this.onToggleExpand,
  });

  Future<void> _launchURL(String? url) async {
    if (url == null || url.isEmpty) return;
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $uri');
    }
  }

  @override
  Widget build(BuildContext context) {
    Color borderColor = Colors.transparent;
    Color glowColor = Colors.transparent;
    double scale = 1.0;

    if (isRevealed) {
      if (isFocused) {
        scale = 1.05;
        if (playerWon) {
          borderColor = isHuman ? kNeonBlue : kNeonGreen;
          glowColor = (isHuman ? kNeonBlue : kNeonGreen).withOpacity(0.6);
        } else {
          borderColor = kNeonRed;
          glowColor = kNeonRed.withOpacity(0.6);
        }
      } else {
        borderColor = Colors.white10;
        scale = 0.95; 
      }
    } else {
      if (isFocused) {
        borderColor = kNeonAmber;
        glowColor = kNeonAmber.withOpacity(0.4);
        scale = 1.02;
      } else {
        borderColor = Colors.white12;
      }
    }

    Color identityColor = isHuman ? kNeonBlue : (playerWon ? kNeonGreen : kNeonRed);

    return GestureDetector(
      onTap: onPanelTap, 
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: kCyberDarkGrey,
            border: Border.all(color: borderColor, width: isFocused ? 2 : 1),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              if (isFocused)
                BoxShadow(color: glowColor, blurRadius: 20, spreadRadius: 1),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Column(
                children: [
                   AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    child: SizedBox(
                      height: isRevealed ? 36 : 0,
                      child: Container(
                        width: double.infinity,
                        color: identityColor.withOpacity(0.2),
                        alignment: Alignment.center,
                        child: Text(
                          isHuman ? "[ HUMAN_SOURCE ]" : "[ AI_GENERATED ]",
                          style: TextStyle(color: identityColor, fontWeight: FontWeight.bold, letterSpacing: 2, fontFamily: 'Courier'),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 15, 20, 0),
                      child: InteractiveFlowPanel(
                        segments: side == "Left" ? task.leftSegments : task.rightSegments,
                        side: side,
                        isRevealed: isRevealed,
                        isSideSelected: isFocused,
                        selectedIndices: selectedIndices,
                        onSentenceTap: onSentenceTap,
                        onPanelTap: onPanelTap,
                        segmentStats: !isHuman ? task.stats['segment_votes'] : null,
                        totalWinners: !isHuman ? (task.stats['ai_spotted_count'] ?? 1) : 1,
                      ),
                    ),
                  ),
                  SizedBox(height: isRevealed ? 60 : 0),
                ],
              ),

              if (isRevealed)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.fastLinearToSlowEaseIn, 
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: isExpanded ? 550 : 160, 
                  child: GestureDetector(
                    onTap: () {
                      if (!isFocused) onPanelTap();
                      else onToggleExpand();
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isExpanded 
                            ? kCyberDarkGrey.withOpacity(0.85) 
                            : Colors.transparent, 
                        gradient: !isExpanded ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            kCyberDarkGrey.withOpacity(0.9),
                            kCyberDarkGrey,
                          ],
                          stops: const [0.0, 0.2, 1.0]
                        ) : null,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!isExpanded)
                             Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Icon(Icons.keyboard_arrow_up, color: identityColor.withOpacity(0.5), size: 16),
                            ),
                          
                          Flexible(
                            child: SingleChildScrollView(
                               physics: const NeverScrollableScrollPhysics(),
                               child: isHuman 
                                  ? _buildHumanInfo(task, identityColor) 
                                  : _buildAiAnalysis(identityColor),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHumanInfo(DuelTask task, Color color) {
    final url = task.meta['url'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isExpanded) const Divider(color: Colors.white12),
        const Text("// ARCHIVE_DATA", style: TextStyle(color: Colors.grey, fontSize: 10)),
        const SizedBox(height: 5),
        // Author
        Text(
          task.meta['author'] ?? "UNKNOWN", 
          style: const TextStyle(color: kNeonBlue, fontSize: 14, fontWeight: FontWeight.bold)
        ),
        // Reference
        Text("Ref: ${task.meta['source'] ?? "Unknown"}", style: const TextStyle(color: Colors.white70, fontSize: 12)),
        // URL
        if (url != null && url.toString().isNotEmpty) ...[
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _launchURL(url),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.link, color: kNeonGreen, size: 14),
                const SizedBox(width: 4),
                Flexible( //
                  child: Text(
                    "SOURCE_LINK_ACCESS >>",
                    style: const TextStyle(
                      color: kNeonGreen, 
                      fontSize: 11, 
                      fontFamily: 'Courier',
                      decoration: TextDecoration.underline,
                      decorationColor: kNeonGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        
        if (isExpanded) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            width: double.infinity,
            decoration: BoxDecoration(
              color: kNeonBlue.withOpacity(0.05), 
              border: Border.all(color: kNeonBlue.withOpacity(0.3))
            ),
            child: const Text(
              "ANALYSIS LOG:\n> Syntax Variance: HIGH\n> Emotional Subtext: DETECTED\n> Contextual Consistency: 99.8%\n\nCONCLUSION: Origin verified as biological neural network.",
              style: TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'Courier', height: 1.6),
            ),
          )
        ]
      ],
    );
  }

  Widget _buildAiAnalysis(Color themeColor) {
    final stats = task.stats;
    int total = stats['total_votes'] ?? 0;
    int wins = stats['ai_spotted_count'] ?? 0;
    Map<String, dynamic> tags = stats['tag_counts'] ?? {};

    double detectionRate = total > 0 ? (wins / total * 100) : 0.0;
    // String rateString = "${detectionRate.toStringAsFixed(1)}%";

    String topFlaw = "NONE";
    int maxCount = -1;
    tags.forEach((key, value) {
      if (value is int && value > maxCount) {
        maxCount = value;
        topFlaw = key;
      }
    });

    if (isExpanded) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: themeColor.withOpacity(0.3)),
              color: themeColor.withOpacity(0.05),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 220, 
                  width: 220,
                  child: AiRadarChart(color: themeColor, tagCounts: tags),
                ),
                const SizedBox(height: 20),
                AnimatedRate(
                  taskId: task.docId,
                  targetValue: detectionRate,
                  style: TextStyle(
                    color: kNeonBlue, 
                    fontSize: 40, 
                    fontWeight: FontWeight.bold, 
                    fontFamily: 'Courier'
                  ),
                ),
                Text("BASED ON $total AGENTS", style: const TextStyle(color: Colors.white24, fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(12),
            width: double.infinity,
            decoration: BoxDecoration(color: Colors.black26, border: Border.all(color: Colors.white10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(">> ANOMALY_REPORT", style: TextStyle(color: themeColor, fontSize: 10, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  "• Primary Flaw: $topFlaw DETECTED\n• Community Consensus: ${detectionRate > 50 ? "HIGH" : "LOW"}\n• AI Evolution Status: PENDING...", 
                  style: const TextStyle(color: Colors.grey, fontSize: 12, fontFamily: 'Courier', height: 1.6)
                ),
              ],
            ),
          )
        ],
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.white10)),
          color: themeColor.withOpacity(0.05),
        ),
        child: Row(
          children: [
            SizedBox(height: 120, width: 120, child: AiRadarChart(color: themeColor, tagCounts: tags)),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedRate(
                    taskId: task.docId,
                    targetValue: detectionRate,
                    style: TextStyle(
                      color: kNeonBlue, 
                      fontSize: 24, 
                      fontWeight: FontWeight.bold, 
                      fontFamily: 'Courier'
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(border: Border.all(color: themeColor)),
                    child: Text("TOP_FLAW: $topFlaw", style: TextStyle(color: themeColor, fontSize: 10)),
                  ),
                ],
              ),
            )
          ],
        ),
      );
    }
  }
}