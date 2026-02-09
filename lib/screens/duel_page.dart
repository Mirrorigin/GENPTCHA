import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import './start_page.dart';
import '../constants/colors.dart';
import '../models/duel_task.dart';
import '../widgets/background_header.dart';
import '../widgets/action_dock.dart';
import '../widgets/interactive_card.dart';
import '../widgets/evol_log.dart';
import '../widgets/data_rain.dart';
import '../services/duel_service.dart';
import '../services/local_storage.dart';

class DuelDisplayPage extends StatefulWidget {
  const DuelDisplayPage({super.key});
  @override
  State<DuelDisplayPage> createState() => _DuelDisplayPageState();
}

class _DuelDisplayPageState extends State<DuelDisplayPage> with TickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  
  late AnimationController _pulseController;

  final DuelService _duelService = DuelService();

  bool _showOnboarding = false;
  bool _hasInitializedIndex = false;

  int _currentTab = 0; // 0: CASE, 1: LOG
  int _currentIndex = 0;
  String? _selectedSide; 
  Set<int> _selectedIndices = {};
  Set<String> _selectedTags = {};
  bool _isRevealed = false; 

  String? _confirmedSide;
  bool _isCardExpanded = false;
  
  Color _backgroundColor = kCyberBlack;

  @override
  void initState() {
    super.initState();

    if (!LocalStorage().isRegistered) {
      setState(() {
        _showOnboarding = true;
      });
    }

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
    _pulseController = AnimationController(duration: const Duration(milliseconds: 800), vsync: this)..repeat(reverse: true);
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _shakeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _resetInteractionState() {
    setState(() {
      _selectedSide = null;
      _selectedIndices.clear();
      _selectedTags.clear();
      _isRevealed = false;
      _confirmedSide = null;
      _isCardExpanded = false;
      _backgroundColor = kCyberBlack;
    });
  }

  void _changeCase(int delta, int totalDocs) {
    int newIndex = _currentIndex + delta;
    if (newIndex < 0 || newIndex >= totalDocs) return;

    setState(() => _currentIndex = newIndex);
    _resetInteractionState();
  }

  void _jumpToLatest(int totalDocs) {
    setState(() {
      _currentIndex = totalDocs - 1;
      _hasInitializedIndex = true; 
    });
    _resetInteractionState();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      color: _backgroundColor,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Stack(
              children: [
              // Background Grid View
                const CyberBackground(),
                Column(
                  children: [
                    _buildTabHeader(snapshotDataLength: 10),
                    Expanded(
                      child: IndexedStack(
                        index: _currentTab,
                        children: [
                          _buildGameStream(),  
                          const EvolutionLogTerminal(),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            CyberDataRain(controller: _confettiController),
            if (_showOnboarding)
                Positioned.fill(
                  child: OnboardingOverlay(
                    onCompleted: () {
                      setState(() {
                        _showOnboarding = false;
                      });
                    },
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameStream() {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        double dx = sin(_shakeController.value * pi * 4) * 8;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('Duel_Tasks_Dev').orderBy('created_at').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: kNeonBlue));
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("NO_DATA_STREAM", style: TextStyle(color: kNeonRed)));

          if (!_hasInitializedIndex && docs.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                _currentIndex = docs.length - 1;
                _hasInitializedIndex = true;
              });
            });
          }

          if (_currentIndex >= docs.length) {
             _currentIndex = docs.length - 1;
          }

          final currentDoc = docs[_currentIndex % docs.length];
          final task = DuelTask.fromFirestore(currentDoc);

          String? historyChoice = LocalStorage().getUserChoice(task.docId);
          Set<int> historyIndices = LocalStorage().getUserHighlights(task.docId);

          bool effectiveRevealed = _isRevealed || historyChoice != null;
          String? effectiveConfirmedSide = historyChoice ?? _confirmedSide;

          Set<int> effectiveIndices = (historyChoice != null && _selectedIndices.isEmpty) 
              ? historyIndices 
              : _selectedIndices;
          
          String? currentFocusSide;
          
          if (_selectedSide != null) {
            currentFocusSide = _selectedSide;
          } else if (effectiveRevealed && effectiveConfirmedSide != null) {
            currentFocusSide = effectiveConfirmedSide;
          } else {
            currentFocusSide = null;
          }

          return Listener(
            onPointerSignal: (event) {
              if (effectiveRevealed && currentFocusSide != null && event is PointerScrollEvent) {
                if (event.scrollDelta.dy < 0 && !_isCardExpanded) {
                  setState(() => _isCardExpanded = true);
                } else if (event.scrollDelta.dy > 0 && _isCardExpanded) {
                  setState(() => _isCardExpanded = false);
                }
              }
            },
            child: Column(
              children: [
                CyberHeader(currentIndex: _currentIndex, isRevealed: _isRevealed),
                Expanded(
                  child: Stack(
                    children: [
                      AnimatedPadding(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutQuart,
                        padding: EdgeInsets.only(
                          left: 50.0, 
                          right: 50.0, 
                          top: 20.0, 
                          bottom: (_selectedSide != null && !effectiveRevealed) ? 40.0 : 20.0
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Left Card
                            Expanded(
                              flex: 1, 
                              child: AnimatedScale(
                                scale: currentFocusSide == "Left" ? 1.0 : 0.98,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutBack, 
                                child: _buildCyberCard(task, "Left", effectiveRevealed, effectiveConfirmedSide, effectiveIndices),
                              ),
                            ),
                            
                            const SizedBox(width: 20),
                            
                            // Right Card
                            Expanded(
                              flex: 1,
                              child: AnimatedScale(
                                scale: currentFocusSide == "Right" ? 1.0 : 0.98,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutBack,
                                child: _buildCyberCard(task, "Right", effectiveRevealed, effectiveConfirmedSide, effectiveIndices),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Navigation Bar
                      Positioned(
                        left: 10,
                        top: 0, bottom: 0,
                        child: Center(
                          child: _buildNavBtn(Icons.arrow_back_ios, () => _changeCase(-1, docs.length), _currentIndex > 0),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        top: 0, bottom: 0,
                        child: Center(
                          child: _buildNavBtn(Icons.arrow_forward_ios, () => _changeCase(1, docs.length), _currentIndex < docs.length - 1),
                        ),
                      ),
                    ],
                  ),
                ),

                effectiveRevealed 
                  ? DuelNextLevelBar(
                    isLastCase: _currentIndex >= docs.length - 1,
                    playerWon: task.isUserWinner(effectiveConfirmedSide),
                    pulseAnimation: _pulseController,
                    onJump: () => _jumpToLatest(docs.length),
                  )
                  : DuelActionDock(
                      selectedSide: _selectedSide,
                      selectedTags: _selectedTags,
                      pulseAnimation: _pulseController,
                      onTagToggle: (tagLabel) {
                        setState(() {
                          if (_selectedTags.contains(tagLabel)) {
                            _selectedTags.remove(tagLabel);
                          } else {
                            _selectedTags.add(tagLabel);
                          }
                        });
                      },
                      onSubmit: () {
                        _revealResult(task);
                      },
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Jump to Next/Previous
  Widget _buildNavBtn(IconData icon, VoidCallback onTap, bool enabled) {
    return SizedBox(
      width: 40,
      child: IconButton(
        icon: Icon(icon, color: enabled ? kNeonBlue.withOpacity(0.5) : Colors.white10),
        onPressed: enabled ? onTap : null,
      ),
    );
  }

  Widget _buildTabHeader({required int snapshotDataLength}) {
    final storage = LocalStorage();
    String name = storage.agentName ?? "UNKNOWN";
    String winRate = "${storage.winRate.toStringAsFixed(0)}%";

    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: kNeonBlue.withOpacity(0.2))),
          color: Colors.black.withOpacity(0.4),
        ),
        child: Row(
          children: [
            // Left: System Title
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "/// AGENT: $name ///",
                  style: TextStyle(color: kNeonGreen, fontFamily: 'Courier', fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text("WIN_RATE: $winRate", style: TextStyle(color: Colors.white70, fontFamily: 'Courier', fontSize: 10)),
                    const SizedBox(width: 8),
                    Text("CASE: 00${_currentIndex + 1}", style: const TextStyle(color: Colors.grey, fontFamily: 'Courier', fontSize: 10)),
                  ],
                )
              ],
            ),
            
            const Spacer(),

            // Right: Tab Switcher
            Container(
              height: 32,
              decoration: BoxDecoration(
                border: Border.all(color: kNeonBlue.withOpacity(0.5)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTabBtn("CASE", 0),
                  Container(width: 1, color: kNeonBlue.withOpacity(0.5)),
                  _buildTabBtn("LOGS", 1),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildTabBtn(String label, int index) {
    bool isActive = _currentTab == index;
    return GestureDetector(
      onTap: () => setState(() => _currentTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        color: isActive ? kNeonBlue.withOpacity(0.2) : Colors.transparent,
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? kNeonBlue : Colors.white38,
            fontFamily: 'Courier',
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildCyberCard(DuelTask task, String side, bool shouldShowResult, String? confirmedSide, Set<int> indicesToShow) {
    bool isHuman = (side == "Left" && task.isLeftHuman) || (side == "Right" && !task.isLeftHuman);
    
    bool isMyFocus = false;
    if (shouldShowResult) {
       isMyFocus = (_selectedSide == side) || (_selectedSide == null && side == confirmedSide);
    } else {
       isMyFocus = _selectedSide == side;
    }
   
    bool playerWon = task.isUserWinner(confirmedSide);

    Set<int> finalIndices = const <int>{};
    if (shouldShowResult) {
      if (side == confirmedSide) {
        finalIndices = indicesToShow;
      }
    } else {
      if (isMyFocus) finalIndices = _selectedIndices;
    }

    return CyberCard(
      task: task,
      side: side,
      isHuman: isHuman,
      isRevealed: shouldShowResult,
      isFocused: isMyFocus,
      isExpanded: isMyFocus && _isCardExpanded,
      playerWon: playerWon,
      selectedIndices: finalIndices,
      onSentenceTap: (index) {
        if (!shouldShowResult) {
          _toggleSelection(side, index);
        }
      },
      onPanelTap: () => setState(() {
         if (isMyFocus) {
           _isCardExpanded = !_isCardExpanded;
         } else {
           _selectedSide = side; 
           _isCardExpanded = false; 
           _clearSelection();
         }
      }),
      onToggleExpand: () => setState(() => _isCardExpanded = !_isCardExpanded),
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
      if (_selectedIndices.contains(index)){
        _selectedIndices.remove(index);
      } else{
        _selectedIndices.add(index);
      }
    });
  }

  void _revealResult(DuelTask task) {
    bool isFirstTime = !LocalStorage().hasVoted(task.docId);

    _confirmedSide = _selectedSide;
    _isCardExpanded = false;
    
    bool playerWon = task.isUserWinner(_confirmedSide);

    setState(() {
      _isRevealed = true;
    });

    if (isFirstTime) {
      // Submit to the server
      _duelService.submitVote(
        taskId: task.docId,
        playerWon: playerWon,
        selectedTags: _selectedTags.toList(),
        highlightedIndices: _selectedIndices.toList(),
      );

      // Save to local
      LocalStorage().saveUserChoice(task.docId, _selectedSide!);
      LocalStorage().saveUserHighlights(task.docId, _selectedIndices);
      LocalStorage().recordGameResult(isWin: playerWon);
    }

    if (playerWon) {
      _confettiController.play();
    } else {
      _shakeController.forward();
      setState(() => _backgroundColor = const Color(0xFF220000));
    }
  }
}