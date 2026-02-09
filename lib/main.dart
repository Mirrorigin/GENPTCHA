import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'constants/colors.dart';
import 'screens/duel_page.dart';
import 'services/local_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await LocalStorage().init();
  try {
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);
  } catch (e) { print(e); }
  runApp(const EnglishDuelApp());
}

class EnglishDuelApp extends StatelessWidget {
  const EnglishDuelApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "GENPTCHA",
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

