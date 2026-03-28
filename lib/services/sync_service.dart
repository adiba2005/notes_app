import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hive/hive.dart';
import '../models/note_model.dart';

class SyncService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ------------------------------------------------------------------
  // 🔄 THE MASTER SYNC (Call this after Login/Signup)
  // ------------------------------------------------------------------
  Future<void> performFullSync() async {
    final user = _auth.currentUser;
    if (user == null) return;

    print("Starting Full Sync...");
    // 1. Push local notes to cloud so we don't lose them
    await uploadAllLocalNotes();
    // 2. Pull cloud notes down to stay updated
    await downloadNotesFromCloud();
    print("Full Sync Complete.");
  }

  // ------------------------------------------------------------------
  // 🔍 FIREBASE DEBUG STATUS
  // ------------------------------------------------------------------
  Future<void> debugFirebaseStatus() async {
    final user = _auth.currentUser;
    print("----------------------------------------");
    print("FIREBASE DEBUG STATUS");
    
    if (user == null) {
      print("User Status   : ❌ NOT LOGGED IN");
      print("----------------------------------------");
      return;
    }

    print("User ID       : ${user.uid}");
    print("Email         : ${user.email}");

    try {
      final snapshot = await _db
          .collection('users')
          .doc(user.uid)
          .collection('notes')
          .get();

      print("Note Count    : ${snapshot.docs.length}");
      
      if (snapshot.docs.isEmpty) {
        print("Cloud Data    : EMPTY");
      } else {
        for (var doc in snapshot.docs) {
          print("Note ID [${doc.id}] : ${doc.data()['title']}");
        }
      }
    } catch (e) {
      print("Firebase Err : $e");
    }
    print("----------------------------------------");
  }

  // 1. Save single note to Firestore
  Future<void> syncNoteToFirebase(NoteModel note) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _db
          .collection('users')
          .doc(user.uid)
          .collection('notes')
          .doc(note.id) 
          .set(note.toMap());
      print("Cloud Save: Note ${note.id} uploaded.");
    } catch (e) {
      print("Cloud Save Error: $e");
    }
  }

  // 2. Upload ALL local Hive notes to Firestore
  Future<void> uploadAllLocalNotes() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      var box = Hive.box<NoteModel>('notesBox');
      if (box.isEmpty) {
        print("Upload Skipped: No local notes to push.");
        return;
      }

      for (var note in box.values) {
        await syncNoteToFirebase(note);
      }
      print("Upload Success: ${box.length} notes pushed to cloud.");
    } catch (e) {
      print("Upload Error: $e");
    }
  }

  // 3. Download all notes from Cloud and save to Hive
  Future<void> downloadNotesFromCloud() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final snapshot = await _db
          .collection('users')
          .doc(user.uid)
          .collection('notes')
          .get();
      
      var box = Hive.box<NoteModel>('notesBox');

      if (snapshot.docs.isNotEmpty) {
        // We have data in cloud, merge/overwrite local
        for (var doc in snapshot.docs) {
          final note = NoteModel.fromMap(doc.data());
          await box.put(note.id, note); 
        }
        print("Download Success: ${snapshot.docs.length} notes synced to Hive.");
      } else {
        print("Download Skipped: Cloud is empty.");
      }
    } catch (e) {
      print("Download Error: $e");
    }
  }

  // 4. Delete note from Cloud
  Future<void> deleteNoteFromCloud(String noteId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _db
          .collection('users')
          .doc(user.uid)
          .collection('notes')
          .doc(noteId)
          .delete();
      print("Cloud Delete: Note $noteId removed.");
    } catch (e) {
      print("Cloud Delete Error: $e");
    }
  }

  // 🚀 REAL-TIME LISTENER (New Recommendation)
  // This allows the app to listen for changes made on other devices
  Stream<QuerySnapshot> getNotesStream() {
    final user = _auth.currentUser;
    return _db
        .collection('users')
        .doc(user?.uid)
        .collection('notes')
        .snapshots();
  }

  // --- Auth Methods ---
  Future<User?> signIntoAccount(String email, String password) async {
    UserCredential res = await _auth.signInWithEmailAndPassword(email: email, password: password);
    return res.user;
  }

  Future<User?> signUpAccount(String email, String password) async {
    UserCredential res = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    return res.user;
  }

  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      final GoogleSignInAuthentication? googleAuth = await googleUser?.authentication;
      if (googleAuth == null) return null;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      UserCredential res = await _auth.signInWithCredential(credential);
      return res.user;
    } catch (e) {
      print("Google Sign-In Error: $e");
      return null;
    }
  }
}