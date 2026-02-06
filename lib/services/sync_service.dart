import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart'; 
import 'package:hive/hive.dart';
import '../models/note_model.dart';

class SyncService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  // Update this with your actual Client ID from the previous step for Web
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: "261390679272-6cp5ushv4i24gtc1iv4jumh1fs5rso8e.apps.googleusercontent.com",
  );

  // --- AUTHENTICATION ---

  Future<User?> signUpAccount(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email, 
        password: password,
      );
      return result.user;
    } catch (e) {
      rethrow; 
    }
  }

  Future<User?> signIntoAccount(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email, 
        password: password,
      );
      await clearLocalData(); 
      return result.user;
    } catch (e) {
      rethrow;
    }
  }

  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential result = await _auth.signInWithCredential(credential);
      await clearLocalData(); 
      return result.user;
    } catch (e) {
      print("Google Sign-In Error: $e");
      return null;
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    await clearLocalData(); 
  }

  Future<void> clearLocalData() async {
    var box = Hive.box<NoteModel>('notesBox');
    await box.clear();
  }

  // --- SYNC LOGIC ---

  // Call this whenever a note is saved/updated in the Editor
  Future<void> syncSingleNote(NoteModel note) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // We use a unique ID based on title/text or a proper ID if your model has one
      await _db.collection('users').doc(user.uid).collection('notes').add({
        'title': note.title,
        'text': note.text,
        'font': note.font,
        'size': note.size,
        'bold': note.bold,
        'italic': note.italic,
        'underline': note.underline,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Upload Error: $e");
    }
  }

  Future<void> downloadNotesFromCloud() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final snapshot = await _db
          .collection('users')
          .doc(user.uid)
          .collection('notes')
          .orderBy('updatedAt', descending: true)
          .get();

      final box = Hive.box<NoteModel>('notesBox');
      await box.clear(); 

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final remoteNote = NoteModel(
          title: data['title'] ?? '',
          text: data['text'] ?? '',
          font: data['font'] ?? 'JameelNooriNastaleeq',
          size: (data['size'] ?? 18.0).toDouble(),
          bold: data['bold'] ?? false,
          italic: data['italic'] ?? false,
          underline: data['underline'] ?? false,
        );
        await box.add(remoteNote);
      }
    } catch (e) {
      print("Download Error: $e");
    }
  }
}