import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:confetti/confetti.dart';
import 'package:fl_chart/fl_chart.dart';
import 'firebase_options.dart';

// --- 赛博配色表 (不动) ---
const Color kCyberBlack = Color(0xFF050505);
const Color kCyberDarkGrey = Color(0xFF1A1A1A);
const Color kNeonGreen = Color(0xFF00FF9D);
const Color kNeonRed = Color(0xFFFF0055);
const Color kNeonBlue = Color(0xFF00E5FF);
const Color kNeonAmber = Color(0xFFFFD600);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  try {
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);
  } catch (e) { print(e); }
  runApp(const EnglishDuelApp());
}

// ---------------------------------------------------------
// 数据模型 (不动)
// ---------------------------------------------------------
class DuelTask {
  final String docId;
  final List<String> leftSegments;
  final List<String> rightSegments;
  final bool isLeftHuman; 
  final Map<String, dynamic> meta;

  DuelTask._internal({
    required this.docId,
    required this.leftSegments,
    required this.rightSegments,
    required this.isLeftHuman,
    required this.meta,
  });

  factory DuelTask.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    List<String> human = List<String>.from(data['segments_human']);
    List<String> ai = List<String>.from(data['segments_ai']);
    bool humanIsOnLeft = Random(doc.id.hashCode).nextBool();
    return DuelTask._internal(
      docId: doc.id,
      isLeftHuman: humanIsOnLeft,
      leftSegments: humanIsOnLeft ? human : ai,
      rightSegments: humanIsOnLeft ? ai : human,
      meta: data['meta'] ?? {},
    );
  }
}

class EnglishDuelApp extends StatelessWidget {
  const EnglishDuelApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "Turing Test Duel",
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: kCyberBlack,
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontFamily: 'Courier', fontSize: 16, height: 1.5, letterSpacing: 0.5),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: kCyberDarkGrey,
        labelStyle: const TextStyle(color: kNeonBlue, fontWeight: FontWeight.bold),
        secondarySelectedColor: kNeonAmber.withOpacity(0.2),
        secondaryLabelStyle: const TextStyle(color: kNeonAmber, fontWeight: FontWeight.bold),
        shape: BeveledRectangleBorder(
          side: const BorderSide(color: kNeonBlue, width: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    ),
    home: const DuelDisplayPage(),
  );
}

class DuelDisplayPage extends StatefulWidget {
  const DuelDisplayPage({super.key});
  @override
  State<DuelDisplayPage> createState() => _DuelDisplayPageState();
}

class _DuelDisplayPageState extends State<DuelDisplayPage> with TickerProviderStateMixin {
  late ConfettiController _confettiController;
  
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  
  // 新增：呼吸灯控制器 (给底部按钮用)
  late AnimationController _pulseController;

  int _currentIndex = 0;
  String? _selectedSide; 
  Set<int> _selectedIndices = {};
  Set<String> _selectedTags = {};
  bool _isRevealed = false; 

  String? _confirmedSide;
  bool _isCardExpanded = false;
  
  Color _backgroundColor = kCyberBlack;

  final List<Map<String, dynamic>> _tagOptions = [
    {'label': 'LOGIC_FAIL', 'icon': "😵"},
    {'label': 'SOULLESS',   'icon': "❄️"},
    {'label': 'ROBOTIC',    'icon': "🤖"},
    {'label': 'FLUFF',      'icon': "☁️"},
    {'label': 'CLICHÉ',     'icon': "💤"},
    {'label': 'PREACHY',    'icon': "📢"},
  ];

  // ✅ 1. 添加 helper 方法：统一判断胜负
  bool _checkIfPlayerWon(DuelTask task) {
    if (_confirmedSide == null) return false;
    bool aiIsOnLeft = !task.isLeftHuman;
    return (_confirmedSide == "Left" && aiIsOnLeft) || 
          (_confirmedSide == "Right" && !aiIsOnLeft);
  }

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(milliseconds: 1500));

    _shakeController = AnimationController(duration: const Duration(milliseconds: 500), vsync: this);
    _shakeAnimation = Tween<double>(begin: 0, end: 15)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeController)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _shakeController.reset();
          setState(() => _backgroundColor = kCyberBlack);
        }
      });

    // 呼吸灯动画
    _pulseController = AnimationController(duration: const Duration(milliseconds: 800), vsync: this)..repeat(reverse: true);
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _shakeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ✅ 新增形状：高速数据碎片 (High-speed Data Bit)
  // 画一个很小的矩形，但在运动中看起来像一个数据点
  Path _drawDataBit(Size size) {
    final path = Path();
    // 形状很简单，就是一个小方块，重点是后面的物理参数
    path.addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    return path;
  }

  // ✅ 新增：满屏数据雨列阵 (Full-width Data Storm)
  // 我们在屏幕顶部横向排布 7 个发射点，形成“瀑布”效果
  Widget _buildDataRainGrid() {
    return Positioned(
      top: -20, // 藏在屏幕上边缘外面一点
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween, // 均匀分布
        children: List.generate(7, (index) {
          // 给每个发射器一点点随机偏移，别太死板
          return ConfettiWidget(
            confettiController: _confettiController,
            blastDirection: pi / 2, // 垂直向下
            
            emissionFrequency: 0.05,
            numberOfParticles: 5, // 每个口出一点，加起来就多了
            
            // 物理参数：高速下落
            maxBlastForce: 4, 
            minBlastForce: 2,
            gravity: 0.5,
            
            shouldLoop: false,
            
            // 颜色：赛博霓虹色
            colors: const [
              kNeonGreen, 
              kNeonBlue, 
              Colors.white,
              Color(0xFF00FFCC)
            ],
            
            createParticlePath: _drawDataBit,
            
            // 尺寸
            minimumSize: const Size(3, 6), 
            maximumSize: const Size(6, 12),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      color: _backgroundColor,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Listener(
          onPointerSignal: (event) {
            if (_isRevealed && _selectedSide != null && event is PointerScrollEvent) {
              // 向上滚 -> 展开
              if (event.scrollDelta.dy < 0 && !_isCardExpanded) {
                setState(() => _isCardExpanded = true);
              } 
              // 向下滚 -> 收起
              else if (event.scrollDelta.dy > 0 && _isCardExpanded) {
                setState(() => _isCardExpanded = false);
              }
            }
          },
          child: Stack(
            children: [
            // 背景网格 (不动)
            Positioned.fill(
              child: Opacity(
                opacity: 0.05,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 20),
                  itemBuilder: (_, __) => Container(decoration: BoxDecoration(border: Border.all(color: Colors.white))),
                ),
              ),
            ),

            // 主内容
            AnimatedBuilder(
                animation: _shakeAnimation,
                builder: (context, child) {
                  double dx = sin(_shakeController.value * pi * 4) * 8;
                  return Transform.translate(offset: Offset(dx, 0), child: child);
                },
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('Duel_Tasks_Dev').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: kNeonBlue));
                    final docs = snapshot.data!.docs;
                    if (docs.isEmpty) return const Center(child: Text("NO_DATA_STREAM", style: TextStyle(color: kNeonRed)));

                    final currentDoc = docs[_currentIndex % docs.length];
                    final task = DuelTask.fromFirestore(currentDoc);

                    return Column(
                      children: [
                        _buildCyberHeader(docs.length),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 20.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: _buildCyberCard(task, "Left")),
                                const SizedBox(width: 40),
                                Expanded(child: _buildCyberCard(task, "Right")),
                              ],
                            ),
                          ),
                        ),
                        _isRevealed 
                          ? _buildNextLevelBar(task) 
                          : _buildActionDock(task),
                      ],
                    );
                  },
                ),
              ),
              _buildDataRainGrid(),
            ],
          ),
        ),
      ),
    );
  }

  // --- 头部 (不动) ---
  Widget _buildCyberHeader(int total) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Column(
          children: [
            Text(
              _isRevealed ? "/// SYSTEM_ANALYSIS_COMPLETE ///" : "/// CASE_FILE_00${_currentIndex + 1} ///",
              style: TextStyle(
                color: _isRevealed ? kNeonGreen : kNeonBlue.withOpacity(0.7),
                fontFamily: 'Courier',
                letterSpacing: 3,
                fontWeight: FontWeight.bold,
                fontSize: 14
              ),
            ),
            const SizedBox(height: 5),
            Container(width: 50, height: 2, color: kNeonBlue.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildCyberCard(DuelTask task, String side) {
    bool isHuman = (side == "Left" && task.isLeftHuman) || (side == "Right" && !task.isLeftHuman);
    bool isMyFocus = _selectedSide == side; // 当前选中的（发光/放大）

    // 计算胜负时，必须使用锁定的 _confirmedSide
    bool playerWon = _isRevealed && _checkIfPlayerWon(task);

    return CyberCard(
      task: task,
      side: side,
      isHuman: isHuman,
      isRevealed: _isRevealed,
      isFocused: isMyFocus, // 传入焦点状态
      isExpanded: isMyFocus && _isCardExpanded,
      playerWon: playerWon, // 传入锁定的胜负状态
      selectedIndices: isMyFocus ? _selectedIndices : const <int>{},
      onSentenceTap: (index) => _toggleSelection(side, index),
      onPanelTap: () => _selectSideOnly(side),
      onToggleExpand: () => setState(() => _isCardExpanded = !_isCardExpanded),
    );
  }

  // --- Action Dock (不动) ---
// ---------------------------------------------------------
  // 核心重构：Action Dock (赛博绿色版 + 底部留白)
  // ---------------------------------------------------------
Widget _buildActionDock(DuelTask task) {
    bool canSubmit = _selectedSide != null; 

    return Container(
      // 保持原有边距
      margin: const EdgeInsets.only(left: 20, right: 20, bottom: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min, 
        mainAxisAlignment: MainAxisAlignment.end, 
        children: [
          // A. 上方悬浮抽屉 (Tags)
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutQuart,
            alignment: Alignment.bottomCenter,
            child: canSubmit
                ? Container(
                    margin: const EdgeInsets.only(bottom: 20), // 增加抽屉和按钮的间距
                    padding: const EdgeInsets.all(20),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: kCyberBlack.withOpacity(0.95),
                      border: Border.all(color: kNeonGreen.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.8), blurRadius: 20, offset: const Offset(0, 5))
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(">> ANOMALY_SOURCE_DETECTED <<", 
                          style: TextStyle(color: kNeonGreen, fontFamily: 'Courier', fontSize: 10, letterSpacing: 1)),
                        const SizedBox(height: 15),
                        Wrap(
                          spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
                          children: _tagOptions.map((tag) => _buildTagChip(tag)).toList(),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // B. 统一控制条 (Control Strip)
          GestureDetector(
            onTap: canSubmit ? () => _revealResult(task) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300), 
              curve: Curves.easeOut,
              height: 56,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                // ✅ 修改点：待机状态不再透明，而是实心的“暗物质”黑灰色
                // 激活状态：荧光绿
                color: canSubmit ? kNeonGreen : const Color(0xFF0F0F0F),
                
                // 边框逻辑：
                // 激活：绿色边框 (其实看不见，因为底色也是绿的，主要是为了占位)
                // 待机：微弱的深灰边框 (Colors.white10)，增加“插槽感”
                border: Border.all(
                  color: canSubmit ? kNeonGreen : Colors.white12, 
                  width: 1.5
                ),
                
                // 统一圆角
                borderRadius: BorderRadius.circular(4),
                
                // 阴影：激活时才有光晕
                boxShadow: canSubmit ? [
                  BoxShadow(color: kNeonGreen.withOpacity(0.6), blurRadius: 20, spreadRadius: 1)
                ] : [],
              ),
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // 文字内容
                      Text(
                        canSubmit ? ">> EXECUTE_PROTOCOL <<" : "AWAITING_DATA_STREAM...",
                        style: TextStyle(
                          // 待机：稍微亮一点的灰 (Colors.white54)，比之前更清晰
                          // 激活：纯黑
                          color: canSubmit ? Colors.black : Colors.white54, 
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Courier',
                          fontSize: 16,
                          letterSpacing: canSubmit ? 2 : 1,
                        ),
                      ),
                      
                      const SizedBox(width: 8),
                      
                      // 光标
                      Opacity(
                        opacity: _pulseController.value > 0.5 ? 1 : 0,
                        child: Container(
                          width: 10, 
                          height: 18, 
                          // 待机
                          color: canSubmit ? Colors.black : Colors.white24
                        ),
                      )
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagChip(Map<String, dynamic> tag) {
    bool isSelected = _selectedTags.contains(tag['label']);
    return FilterChip(
      label: Text(tag['label']),
      avatar: Text(tag['icon']),
      selected: isSelected,
      onSelected: (bool value) {
        setState(() {
          if (value) _selectedTags.add(tag['label']);
          else _selectedTags.remove(tag['label']);
        });
      },
      backgroundColor: Colors.black,
      selectedColor: kNeonBlue.withOpacity(0.2),
      labelStyle: TextStyle(
        color: isSelected ? kNeonBlue : Colors.grey,
        fontFamily: 'Courier',
        fontWeight: FontWeight.bold,
        fontSize: 12
      ),
      checkmarkColor: kNeonBlue,
      shape: BeveledRectangleBorder(
        side: BorderSide(color: isSelected ? kNeonBlue : Colors.white24),
        borderRadius: BorderRadius.circular(4)
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }

  // ✅ 3. 优化底部按钮：变小、变精致、Outlined风格
  Widget _buildNextLevelBar(DuelTask task) {
    bool playerWon = _checkIfPlayerWon(task);

    Color themeColor = playerWon ? kNeonGreen : kNeonRed;

    return Container(
      // 保持之前的间距
      margin: const EdgeInsets.only(top: 40, left: 20, right: 20, bottom: 40),
      height: 56, 
      width: double.infinity,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _currentIndex++;
            _selectedSide = null;
            _clearSelection();
            _isRevealed = false;
            _confirmedSide = null;
            _backgroundColor = kCyberBlack;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: themeColor.withOpacity(0.15),
            
            border: Border.all(color: themeColor, width: 1.5),
            borderRadius: BorderRadius.circular(4),
            
            // ✅ 光晕
            boxShadow: [
              BoxShadow(color: themeColor.withOpacity(0.2), blurRadius: 15, spreadRadius: 0)
            ],
          ),
          alignment: Alignment.center,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "LOAD_NEXT_CASE >>", 
                    // ✅ 修改点：黑字 (在白底上)
                    style: TextStyle(
                      color: themeColor, // 文字发光
                      fontSize: 16, 
                      fontWeight: FontWeight.bold, 
                      fontFamily: 'Courier', 
                      letterSpacing: 2,
                      shadows: [Shadow(color: themeColor.withOpacity(0.8), blurRadius: 8)]
                    )
                  ),
                  const SizedBox(width: 10),
                  // 光标跟随文字颜色
                  Opacity(
                    opacity: _pulseController.value > 0.5 ? 1 : 0,
                    child: Container(width: 8, height: 16, color: themeColor),
                  )
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _clearSelection() {
    _selectedIndices.clear();
    _selectedTags.clear();
  }

  void _toggleSelection(String side, int index) {
    if (_isRevealed) return; 
    setState(() {
      if (_selectedSide != side) {
        _selectedSide = side;
        _clearSelection();
      }
      if (_selectedIndices.contains(index)) _selectedIndices.remove(index);
      else _selectedIndices.add(index);
    });
  }

  void _selectSideOnly(String side) {
    setState(() {
      if (_selectedSide != side) {
        _selectedSide = side; // 仅改变视觉焦点
        _isCardExpanded = false;
        // 如果还没提交，也同时更新数据选择
        if (!_isRevealed) {
          _clearSelection();
        }
      }
    });
  }

  // ✅ 修改：提交时锁定答案
  void _revealResult(DuelTask task) {
    // 锁定当前选择作为最终答案
    _confirmedSide = _selectedSide;
    _isCardExpanded = false;

    bool playerWon = _checkIfPlayerWon(task);

    setState(() {
      _isRevealed = true;
    });

    if (playerWon) {
      _confettiController.play();
    } else {
      _shakeController.forward();
      setState(() => _backgroundColor = const Color(0xFF220000));
    }
  }
}

// ---------------------------------------------------------
// 流式面板 (不动)
// ---------------------------------------------------------
class InteractiveFlowPanel extends StatefulWidget {
  final List<String> segments;
  final String side; 
  final bool isRevealed;
  final bool isSideSelected; 
  final Set<int> selectedIndices;
  final Function(int) onSentenceTap; 
  final VoidCallback onPanelTap;     

  const InteractiveFlowPanel({
    super.key, required this.segments, required this.side, required this.isRevealed,
    required this.isSideSelected, required this.selectedIndices, required this.onSentenceTap, required this.onPanelTap,
  });

  @override
  State<InteractiveFlowPanel> createState() => _InteractiveFlowPanelState();
}

class _InteractiveFlowPanelState extends State<InteractiveFlowPanel> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onPanelTap,
      child: Container(
        color: Colors.transparent, 
        child: SingleChildScrollView( 
          padding: const EdgeInsets.all(20),
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 16, color: Colors.white70, height: 1.8, fontFamily: 'Georgia'), 
              children: _buildTextSpans(),
            ),
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _buildTextSpans() {
    List<InlineSpan> spans = [];
    for (int i = 0; i < widget.segments.length; i++) {
      String sentence = widget.segments[i];
      String displayText = (i == widget.segments.length - 1) ? sentence : "$sentence ";
      bool isSelected = widget.selectedIndices.contains(i);
      bool isHovered = (_hoveredIndex == i);

      Color? bgColor;
      Color textColor = Colors.white70;

      if (isSelected) {
         bgColor = kNeonAmber.withOpacity(0.5);
         textColor = Colors.white;
      } else if (!widget.isRevealed && isHovered) {
         bgColor = Colors.white.withOpacity(0.05);
      }

      spans.add(
        TextSpan(
          text: displayText,
          style: TextStyle(
            backgroundColor: bgColor,
            color: textColor,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
          onEnter: widget.isRevealed ? null : (_) => setState(() => _hoveredIndex = i),
          onExit: widget.isRevealed ? null : (_) => setState(() => _hoveredIndex = null),
          recognizer: TapGestureRecognizer()..onTap = () {
             if (!widget.isRevealed) widget.onSentenceTap(i);
          },
        ),
      );
    }
    return spans;
  }
}

// ---------------------------------------------------------
// 雷达图 (不动)
// ---------------------------------------------------------
class AiRadarChart extends StatelessWidget {
  final Color color;
  const AiRadarChart({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return RadarChart(
      RadarChartData(
        radarTouchData: RadarTouchData(enabled: false),
        dataSets: [
          RadarDataSet(
            // ✅ 填充和边框变蓝
            fillColor: color.withOpacity(0.3),
            borderColor: color,
            entryRadius: 0, 
            dataEntries: [
              const RadarEntry(value: 3), 
              const RadarEntry(value: 5), 
              const RadarEntry(value: 4), 
              const RadarEntry(value: 2), 
              const RadarEntry(value: 4), 
            ],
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
          const titles = ['LOGIC', 'EMOTION', 'STYLE', 'FLUFF', 'CLICHÉ'];
          return RadarChartTitle(text: titles[index]);
        },
      ),
    );
  }
}

// ---------------------------------------------------------
// ✅ 新增组件：交互式赛博卡片 (支持滚轮展开)
// ---------------------------------------------------------
class CyberCard extends StatelessWidget {
  final DuelTask task;
  final String side;
  final bool isHuman;
  final bool isRevealed;
  final bool isFocused;
  final bool isExpanded; // ✅ 接收外部状态
  final bool playerWon;
  final Set<int> selectedIndices;
  final Function(int) onSentenceTap;
  final VoidCallback onPanelTap;
  final VoidCallback onToggleExpand; // ✅ 回调

  const CyberCard({
    super.key, required this.task, required this.side, required this.isHuman,
    required this.isRevealed, required this.isFocused, required this.isExpanded,
    required this.playerWon, required this.selectedIndices, required this.onSentenceTap, 
    required this.onPanelTap, required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    // 颜色逻辑 (保持不变)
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
          child: Stack(
            children: [
              // 底层内容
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
                    child: InteractiveFlowPanel(
                      segments: side == "Left" ? task.leftSegments : task.rightSegments,
                      side: side,
                      isRevealed: isRevealed,
                      isSideSelected: isFocused,
                      selectedIndices: selectedIndices,
                      onSentenceTap: onSentenceTap,
                      onPanelTap: onPanelTap,
                    ),
                  ),
                  SizedBox(height: isRevealed ? 60 : 0),
                ],
              ),

              // 顶层蒙版
              if (isRevealed)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.fastLinearToSlowEaseIn, 
                  bottom: 0,
                  left: 0,
                  right: 0,
                  // 展开高度增加，给大图留空间
                  height: isExpanded ? 550 : 160, 
                  child: GestureDetector(
                    // 点击蒙版切换展开
                    onTap: () {
                      if (!isFocused) onPanelTap(); // 如果没选中，先选中
                      else onToggleExpand(); // 如果选中了，切换展开
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        // ✅ 通透感修复：0.8 的透明度，配合一点深灰色，既能看清字又能遮挡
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
                          
                          // ✅ 核心内容区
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isExpanded) const Divider(color: Colors.white12),
        const Text("// ARCHIVE_DATA", style: TextStyle(color: Colors.grey, fontSize: 10)),
        const SizedBox(height: 5),
        Text(
          task.meta['author'] ?? "UNKNOWN", 
          style: const TextStyle(color: kNeonBlue, fontSize: 14, fontWeight: FontWeight.bold)
        ),
        Text("Ref: ${task.meta['source'] ?? "Unknown"}", style: const TextStyle(color: Colors.white70, fontSize: 12)),
        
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

  // ✅ 布局重构：AI 分析面板
  Widget _buildAiAnalysis(Color themeColor) {
    // 如果展开了，使用 Column (大图模式)
    // 如果收起了，使用 Row (紧凑模式)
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
                // ✅ 巨型雷达图
                SizedBox(
                  height: 220, 
                  width: 220,
                  child: AiRadarChart(color: themeColor),
                ),
                const SizedBox(height: 20),
                Text("DETECTION_RATE", style: TextStyle(color: themeColor, fontSize: 10, letterSpacing: 2)),
                const Text("82.4%", style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold, fontFamily: 'Courier')),
              ],
            ),
          ),
          const SizedBox(height: 15),
          // 详细数据列表
          Container(
            padding: const EdgeInsets.all(12),
            width: double.infinity,
            decoration: BoxDecoration(color: Colors.black26, border: Border.all(color: Colors.white10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(">> ANOMALY_REPORT", style: TextStyle(color: themeColor, fontSize: 10, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text("• Logic Consistency: PERFECT (Suspicious)\n• Emotional Depth: FLAT\n• Repetitive Structures: DETECTED", 
                  style: TextStyle(color: Colors.grey, fontSize: 12, fontFamily: 'Courier', height: 1.6)),
              ],
            ),
          )
        ],
      );
    } else {
      // ✅ 收起状态：保持原有的紧凑 Row
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.white10)),
          color: themeColor.withOpacity(0.05),
        ),
        child: Row(
          children: [
            SizedBox(height: 120, width: 120, child: AiRadarChart(color: themeColor)),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("DETECTION_RATE", style: TextStyle(color: themeColor, fontSize: 10)),
                  const Text("82.4%", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Courier')),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(border: Border.all(color: themeColor)),
                    child: Text("TOP_FLAW: LOGIC", style: TextStyle(color: themeColor, fontSize: 10)),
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
