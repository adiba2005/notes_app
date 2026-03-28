import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:notes_app/main.dart'; 
import '../models/note_model.dart';
import '../widgets/note_card.dart';
import 'note_editor.dart';
import 'login_signup.dart'; 
import '../theme.dart'; 
import '../services/sync_service.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<NoteModel> _notes = [];
  final List<NoteModel> _deletedNotes = [];
  final List<Map<dynamic, dynamic>> _notesWithKeys = [];

  String _searchQuery = '';
  String _selectedThemeName = 'Lemonade';
  // ignore: unused_field
  final bool _isSyncing = false; 
  bool _viewingStarredOnly = false;

  Box<NoteModel>? notesBox;

  final List<String> _fonts = [
    'JameelNooriNastaleeq',
    'MehrNastaleeq',
    'Nafees',
    'NotoSansArabic',
  ];

  Map<String, Color> get theme => AppThemes.getThemeByName(_selectedThemeName);

  Color get _iconColor {
    return theme['secondary_text'] ?? Colors.grey.shade700;
  }

  @override
  void initState() {
    super.initState();
    _initializeAppData();
    // NEW: Check login status immediately on app open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUserAndShowAuth();
    });
  }

  // --- NEW AUTOMATIC AUTH LOGIC ---
  void _checkUserAndShowAuth() {
    if (FirebaseAuth.instance.currentUser == null) {
      _showAuthDialog();
    } else {
      // Auto-sync data if user is already logged in
      SyncService().downloadNotesFromCloud().then((_) => _loadNotesFromHive());
    }
  }
  
  void _showAuthDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Forces user to login/signup
      builder: (ctx) => AlertDialog(
        backgroundColor: theme['card'],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text('اکاؤنٹ سے منسلک کریں', 
          textAlign: TextAlign.center,
          style: TextStyle(color: theme['primary_text'], fontFamily: 'JameelNooriNastaleeq')),
        content: Text(
          "اپنے نوٹس کو محفوظ کرنے اور تمام ڈیوائسز پر دیکھنے کے لیے لاگ ان کریں۔",
          textAlign: TextAlign.center,
          style: TextStyle(color: theme['secondary_text']),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: theme['button']),
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await Navigator.push(
                context, 
                MaterialPageRoute(builder: (_) => LoginSignupScreen(themeName: _selectedThemeName))
              );
              if (success == true) {
                // Perform full sync after successful login
                await SyncService().performFullSync();
                _loadNotesFromHive();
              }
            },
            child: Text('لاگ ان / سائن اپ', style: TextStyle(color: theme['text_on_button'])),
          ),
        ],
      ),
    );
  }

  Future<void> _initializeAppData() async {
    final savedTheme = await AppThemes.loadThemePreference();
    setState(() {
      _selectedThemeName = savedTheme;
    });
    await _loadNotesFromHive();
  }

  Future<void> _loadNotesFromHive() async {
    notesBox = Hive.box<NoteModel>('notesBox');
    _notes.clear();
    _notesWithKeys.clear();
    for (var key in notesBox!.keys) {
      final note = notesBox!.get(key);
      if (note != null) {
        _notes.add(note);
        _notesWithKeys.add({"key": key, "note": note});
      }
    }
    setState(() {});
    printHiveDebugStatus();
  }

  dynamic _getOriginalHiveKey(NoteModel note) {
    final found = _notesWithKeys.firstWhere(
      (item) =>
          item["note"].id == note.id,
      orElse: () => {},
    );
    return found["key"];
  }

  Future<void> _updateNoteInHive(int hiveIndex, NoteModel updated) async {
    await notesBox!.putAt(hiveIndex, updated.copyWith());
    // REAL-TIME SYNC: Update in Firebase
    await SyncService().syncNoteToFirebase(updated);
  }

  Future<void> _deleteNoteFromHiveKey(dynamic hiveKey, String noteId) async {
    await notesBox!.delete(hiveKey);
    // REAL-TIME SYNC: Delete from Firebase
    await SyncService().deleteNoteFromCloud(noteId);
  }

  // Logic to toggle Favorite/Star status
  Future<void> _toggleStar(NoteModel note) async {
    final hiveIndex = notesBox!.values.toList().indexWhere((n) => n.id == note.id);
    if (hiveIndex != -1) {
      final updatedNote = note.copyWith(isStarred: !note.isStarred);
      await _updateNoteInHive(hiveIndex, updatedNote);
      _loadNotesFromHive();
    }
  }

  void _openFontAndTitleDialog() {
    final titleController = TextEditingController();
    String selectedFont = _fonts.first;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme['card'],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(
          'نیا نوٹ بنائیں', 
          style: TextStyle(
            fontWeight: FontWeight.w600, 
            color: theme['primary_text'],
            fontFamily: 'JameelNooriNastaleeq',
          ),
          textAlign: TextAlign.center,
        ),
        content: Directionality(
          textDirection: TextDirection.rtl, 
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                textAlign: TextAlign.right,
                style: TextStyle(color: theme['primary_text']),
                decoration: InputDecoration(
                  hintText: 'عنوان درج کریں...', 
                  hintStyle:
                      TextStyle(color: theme['primary_text']!.withOpacity(0.5)),
                  filled: true,
                  fillColor: theme['background'], 
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 12.0, horizontal: 15.0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: theme['currentLine'] ?? theme['card']!, width: 1.0),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: theme['button']!, width: 2.0),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              StatefulBuilder(builder: (context, setInnerState) {
                return DropdownButtonFormField<String>(
                  value: selectedFont,
                  dropdownColor: theme['background'],
                  style: TextStyle(color: theme['primary_text']),
                  decoration: InputDecoration(
                    labelText: 'فونٹ منتخب کریں', 
                    labelStyle: TextStyle(color: theme['primary_text']),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 12.0, horizontal: 15.0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: theme['currentLine'] ?? theme['card']!, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: theme['currentLine'] ?? theme['card']!, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: theme['button']!, width: 2.0),
                    ),
                  ),
                  icon: Icon(Icons.arrow_drop_down_outlined,
                      color: _iconColor),
                  onChanged: (newFont) {
                    setInnerState(() => selectedFont = newFont!);
                  },
                  items: _fonts.map((font) {
                    return DropdownMenuItem(
                      value: font,
                      child: Text(
                        font,
                        style: TextStyle(
                            fontFamily: font,
                            color: theme['primary_text']),
                      ),
                    );
                  }).toList(),
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('منسوخ کریں', 
                style: TextStyle(color: theme['secondary_text'])),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme['button'],
              foregroundColor: theme['text_on_button'],
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 4.0,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NoteEditor(
                    fontFamily: selectedFont,
                    title: titleController.text.isEmpty
                        ? 'بغیر عنوان کا نوٹ'
                        : titleController.text,
                    onSave: (noteData) async {
                      // REAL-TIME SYNC: Save new note to Firebase
                      await SyncService().syncNoteToFirebase(noteData);
                      _loadNotesFromHive();
                    },
                    themeName: _selectedThemeName,
                    theme: theme,
                  ),
                ),
              );
            },
            child: const Text('جاری رکھیں'), 
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(int originalIndex) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme['card'],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(
          'تصدیق کریں', 
          style:
              TextStyle(color: theme['primary_text'], fontWeight: FontWeight.w600),
        ),
        content: Text(
          'کیا آپ واقعی اس نوٹ کو حذف کرنا چاہتے ہیں؟', 
          textAlign: TextAlign.right,
          style: TextStyle(fontSize: 16, color: theme['secondary_text']),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('نہیں', style: TextStyle(color: theme['secondary_text'])), 
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700, 
              foregroundColor: Colors.white,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 4.0,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ہاں'), 
          ),
        ],
      ),
    );

    if (result == true) _deleteNoteAt(originalIndex);
  }

  void _deleteNoteAt(int originalIndex) async {
    if (originalIndex < 0 || originalIndex >= _notes.length) return;

    final note = _notes[originalIndex];
    final hiveKey = _getOriginalHiveKey(note);

    if (hiveKey != null) {
      _deletedNotes.add(note);
      await _deleteNoteFromHiveKey(hiveKey, note.id);
    }
    await _loadNotesFromHive();
    printHiveDebugStatus();
  }

  void _showDeletedNotes() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Container(
            padding: const EdgeInsets.all(16),
            height: 400,
            decoration: BoxDecoration(
              color: theme['card'], 
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    'حذف شدہ نوٹس', 
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme['primary_text'],
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: _deletedNotes.isEmpty
                      ? Center(
                          child: Text('کوئی حذف شدہ نوٹس نہیں ہیں۔', 
                              style: TextStyle(color: theme['primary_text']!.withOpacity(0.7))))
                      : ListView.builder(
                          itemCount: _deletedNotes.length,
                          itemBuilder: (ctx, index) {
                            final note = _deletedNotes[index];
                            return Directionality(
                              textDirection: TextDirection.rtl,
                              child: Card(
                                color: theme['background'],
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                child: ListTile(
                                  title: Text(note.title,
                                      style: TextStyle(color: theme['primary_text'], fontWeight: FontWeight.w500)),
                                  subtitle: Text(
                                    note.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: theme['secondary_text']!.withOpacity(0.8)),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.restore_rounded, color: Colors.green),
                                        onPressed: () async {
                                          await notesBox!.add(note);
                                          // REAL-TIME SYNC: Restore to Firebase
                                          await SyncService().syncNoteToFirebase(note);
                                          setModalState(() => _deletedNotes.removeAt(index));
                                          _loadNotesFromHive();
                                        },
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.close_rounded, 
                                            color: Colors.red.shade700),
                                        onPressed: () {
                                          setModalState(() => _deletedNotes.removeAt(index));
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

Future<void> _confirmLogout() async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: theme['card'],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      title: Text(
        'لاگ آؤٹ',
        textAlign: TextAlign.right,
        style: TextStyle(
          color: theme['primary_text'], 
          fontWeight: FontWeight.bold,
          fontFamily: 'JameelNooriNastaleeq'
        ),
      ),
      content: Text(
        'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟',
        textAlign: TextAlign.right,
        style: TextStyle(color: theme['secondary_text']),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('منسوخ کریں', style: TextStyle(color: theme['secondary_text'])),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade700,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('ہاں'),
        ),
      ],
    ),
  );

  if (result == true) {
    _performLogout();
  }
}

Future<void> _performLogout() async {
  await FirebaseAuth.instance.signOut();
  // Clear local Hive notes on logout
  await notesBox?.clear();
  _notes.clear();
  _notesWithKeys.clear();
  setState(() {});

  if (mounted) {
    Navigator.pop(context); // Close the drawer
    _showAuthDialog();      // Show login dialog
  }
}
  Widget _buildThemeSelectorInMenu() {
    return ListTile(
      leading: Icon(Icons.palette_outlined, color: theme['secondary_text']),
      title: Text('App Theme', style: TextStyle(color: theme['primary_text'])),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          dropdownColor: theme['background'],
          value: _selectedThemeName,
          onChanged: (newTheme) async {
            if (newTheme != null) {
              await AppThemes.saveThemePreference(newTheme);
              setState(() => _selectedThemeName = newTheme);
            }
          },
          items: AppThemes.themes
              .map((t) => DropdownMenuItem(
                    value: t['name'] as String,
                    child: Text(t['name'] as String,
                        style: TextStyle(color: theme['primary_text'])),
                  ))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0, left: 12.0, right: 12.0, bottom: 8.0),
      child: Row(
        children: [
          Builder(
            builder: (context) => IconButton(
              icon: Icon(Icons.menu_rounded, color: _iconColor), 
              onPressed: () => Scaffold.of(context).openDrawer(),
              splashRadius: 24,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: TextField(
                textAlign: TextAlign.right,
                style: TextStyle(color: theme['primary_text']),
                decoration: InputDecoration(
                  hintText: 'نوٹس تلاش کریں...', 
                  hintStyle:
                      TextStyle(color: theme['secondary_text']!.withOpacity(0.7)),
                  prefixIcon:
                      Icon(Icons.search_rounded, color: theme['secondary_text']),
                  filled: true,
                  fillColor: theme['card'], 
                  contentPadding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 15.0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide:
                        BorderSide(color: theme['currentLine'] ?? theme['card']!, width: 1.0),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide:
                        BorderSide(color: theme['button']!, width: 2.0),
                  ),
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Filter notes based on Search AND Starred-only view
    final filteredNotes = _notes.where((note) {
      final matchesSearch = note.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                            note.text.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStarFilter = _viewingStarredOnly ? note.isStarred : true;
      return matchesSearch && matchesStarFilter;
    }).toList();
    
    return Scaffold(
      backgroundColor: theme['background'],
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme['button'],
        onPressed: _openFontAndTitleDialog,
        shape: const CircleBorder(), 
        elevation: 6.0,
        child: Icon(Icons.add_rounded, color: theme['text_on_button']),
      ),
      drawer: Drawer(
        backgroundColor: theme['card'],
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: theme['currentLine'] ?? theme['card']),
              child: Text('Menu',
                  style:
                      TextStyle(color: theme['primary_text'], fontSize: 24, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: Icon(Icons.note_alt_rounded, color: theme['secondary_text']), 
              title:
                  Text('All Notes', style: TextStyle(color: theme['primary_text'])),
              onTap: () {
                setState(() => _viewingStarredOnly = false);
                Navigator.pop(context);
              }
            ),
            ListTile(
              leading: const Icon(Icons.star_rounded, color: Colors.amber), 
              title: Text('Starred Notes', style: TextStyle(color: theme['primary_text'])),
              onTap: () {
                setState(() => _viewingStarredOnly = true);
                Navigator.pop(context);
                },
              ),

            ListTile(
              leading: Icon(Icons.delete_rounded, color: Colors.red.shade700), 
              title: Text('Recently Deleted',
                  style: TextStyle(color: theme['primary_text'])),
              onTap: () {
                Navigator.pop(context);
                _showDeletedNotes();
              },
            ),
            
            ListTile(
              leading: Icon(Icons.logout, color: theme['secondary_text']),
              title: Text('Logout', style: TextStyle(color: theme['primary_text'])),
              onTap: _confirmLogout
            ),
            const Divider(),
            _buildThemeSelectorInMenu(),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            // Header to show when in Starred View
            if (_viewingStarredOnly)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("ستارہ شدہ نوٹس", style: TextStyle(color: theme['primary_text'], fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: Icon(Icons.close, color: theme['secondary_text'], size: 20),
                      onPressed: () => setState(() => _viewingStarredOnly = false),
                    )
                  ],
                ),
              ),
            Expanded(
              child: filteredNotes.isEmpty
                  ? Center(
                      child: Text(_viewingStarredOnly ? 'کوئی ستارہ شدہ نوٹ موجود نہیں ہے۔' : 'کوئی نوٹس موجود نہیں ہیں۔', 
                          style: TextStyle(
                              fontSize: 16,
                              color: theme['secondary_text']!.withOpacity(0.7))),
                    )
                  : Directionality(
                      textDirection: TextDirection.rtl,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                        itemCount: filteredNotes.length,
                        itemBuilder: (context, index) {
                          final note = filteredNotes[index];
                          final originalIndex = _notes.indexOf(note);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: NoteCard(
                              note: note,
                              theme: theme,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => NoteEditor(
                                      fontFamily: note.font,
                                      title: note.title,
                                      existingNote: note,
                                      onSave: (updatedNote) async {
                                        final hiveIndex = notesBox!.values
                                            .toList()
                                            .indexWhere((n) => n.id == note.id);
                                        if (hiveIndex != -1) {
                                          await _updateNoteInHive(
                                              hiveIndex, updatedNote);
                                        }
                                        _loadNotesFromHive();
                                      },
                                      themeName: _selectedThemeName,
                                      theme: theme,
                                    ),
                                  ),
                                );
                              },
                              onDelete: () => _confirmDelete(originalIndex),
                              // Logic passed to the widget to handle star toggling
                              onStarToggle: () => _toggleStar(note),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}