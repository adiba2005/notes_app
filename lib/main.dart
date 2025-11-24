import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'models/note_model.dart';
import 'screens/home_screen.dart';

// Utility function to print Hive status
void printHiveDebugStatus() {
  try {
    final box = Hive.box<NoteModel>('notesBox');

    print("----------------------------------------");
    print("HIVE DEBUG STATUS");
    print("Box Name      : ${box.name}");
    print("Is Open?      : ${box.isOpen}");
    print("Keys Found    : ${box.keys.toList()}");
    print("Values Count  : ${box.length}");
    print("All Values    : ${box.values.toList()}");
    print("----------------------------------------");
  } catch (e) {
    print("❌ ERROR accessing Hive Box for debug: $e");
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) Initialize Hive
  await Hive.initFlutter();
  print("👉 Hive.initFlutter() completed");

  // 2) Register adapter
  Hive.registerAdapter(NoteModelAdapter());
  print("👉 NoteModelAdapter registered");

  // 3) Open Box
  try {
    await Hive.openBox<NoteModel>('notesBox');
    print("👉 notesBox opened successfully");
  } catch (e) {
    print("❌ ERROR opening Hive Box: $e");
  }

  // 4) Initial Debug log (only runs on full restart)
  printHiveDebugStatus();

  runApp(const NotesApp());
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Urdu Notes',
      theme: ThemeData(
        fontFamily: 'JameelNooriNastaleeq',
        scaffoldBackgroundColor: const Color(0xFFF3F0FB),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}