import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../constants/tags.dart';

class AiRadarChart extends StatelessWidget {
  final Color color;
  final Map<String, dynamic> tagCounts;

  const AiRadarChart({
    super.key, 
    required this.color,
    required this.tagCounts,
  });

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> sourceTags = kTagOptions;

    // Normalized preparation
    double maxVote = 10.0;
    for (var val in tagCounts.values) {
      if (val is int && val > maxVote) maxVote = val.toDouble();
    }

    List<RadarEntry> entries = sourceTags.map((tagConfig) {
      String key = tagConfig['label'];
      int count = tagCounts[key] ?? 0;
      double value = (count / maxVote) * 5; 
      return RadarEntry(value: value);
    }).toList();

    return RadarChart(
      RadarChartData(
        radarTouchData: RadarTouchData(enabled: false),
        dataSets: [
          RadarDataSet(
            fillColor: color.withOpacity(0.3),
            borderColor: color,
            entryRadius: 0, 
            dataEntries: entries,
            borderWidth: 2,
          ),
        ],
        radarBackgroundColor: Colors.black26,
        borderData: FlBorderData(show: false),
        radarBorderData: const BorderSide(color: Colors.white12),
        titlePositionPercentageOffset: 0.2,
        titleTextStyle: const TextStyle(color: Colors.white38, fontSize: 8, fontFamily: 'Courier'),
        tickCount: 1,
        ticksTextStyle: const TextStyle(color: Colors.transparent),
        tickBorderData: const BorderSide(color: Colors.transparent),
        gridBorderData: const BorderSide(color: Colors.white12, width: 0.5),
        getTitle: (index, angle) {
          String label = sourceTags[index]['label'];
          return RadarChartTitle(text: label);
        },
      ),
    );
  }
}