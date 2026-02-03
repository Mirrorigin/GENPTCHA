import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Firebase to connect to your project
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const EnglishDuelApp());
}

class EnglishDuelApp extends StatelessWidget {
  const EnglishDuelApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData.dark(), // Hackathon dark style
    home: const DuelDisplayPage(),
  );
}

class DuelDisplayPage extends StatefulWidget {
  const DuelDisplayPage({super.key});
  @override
  State<DuelDisplayPage> createState() => _DuelDisplayPageState();
}

class _DuelDisplayPageState extends State<DuelDisplayPage> {
  int _currentIndex = 0; // To toggle between the 3 tasks you generated

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("English Literature: AI vs Human"),
        centerTitle: true,
      ),
      // StreamBuilder listens to your 'Duel_Tasks' collection in real-time
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('Duel_Tasks_Dev').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("No data found. Run generator.py!"));

          // Loop through the tasks if we have more than one
          var currentDoc = docs[_currentIndex % docs.length];
          var humanText = List<String>.from(currentDoc['segments_human']);
          var aiText = List<String>.from(currentDoc['segments_ai']);
          var meta = currentDoc['meta'];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text("Challenge ${_currentIndex + 1} of ${docs.length}", 
                  style: const TextStyle(fontSize: 18, color: Colors.blueAccent)),
              ),
              Expanded(
                child: Row(
                  children: [
                    // Column A
                    Expanded(child: _buildTextPanel("Option A", humanText)),
                    const VerticalDivider(width: 1, color: Colors.white24),
                    // Column B
                    Expanded(child: _buildTextPanel("Option B", aiText)),
                  ],
                ),
              ),
              // Control Bar to switch between the 3 tasks
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: ElevatedButton.icon(
                  onPressed: () => setState(() => _currentIndex++),
                  icon: const Icon(Icons.refresh),
                  label: const Text("Next Random Task"),
                ),
              ),
              // Hidden info for your debug (Don't show this to players later!)
              Text("Debug Info: Origin is ${meta['author']} - ${meta['source']}", 
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 10),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTextPanel(String title, List<String> segments) {
    return Container(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.amber)),
          const SizedBox(height: 15),
          Expanded(
            child: ListView.builder(
              itemCount: segments.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(segments[index], style: const TextStyle(fontSize: 17, height: 1.4)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}