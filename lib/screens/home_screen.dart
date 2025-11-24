import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:notes_app/main.dart'; // For printHiveDebugStatus()
import '../models/note_model.dart';
import '../widgets/note_card.dart';
import 'note_editor.dart';
import '../theme.dart'; // For AppThemes

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Main list of notes displayed on the home screen
  final List<NoteModel> _notes = [];

  // Temporary list to hold recently deleted notes (in memory only)
  final List<NoteModel> _deletedNotes = [];

  // List to map NoteModel objects to their unique Hive key for deletion/lookup
  final List<Map<dynamic, dynamic>> _notesWithKeys = [];

  String _searchQuery = '';
  bool _isGrid = true;
  String _selectedThemeName = 'Dracula';

  Box<NoteModel>? notesBox;

  // List of fonts for the Urdu notes
  final List<String> _fonts = [
    'JameelNooriNastaleeq',
    'MehrNastaleeq',
    'Nafees',
    'NotoSansArabic',
  ];

  // Getter to easily access the selected theme colors
  Map<String, Color> get theme => AppThemes.getThemeByName(_selectedThemeName);

  // Custom getter for the icon color, which should be low-contrast and professional
  Color get _iconColor {
    // For UK Professional/Classic/Minimalist: use secondary_text or a slightly
    // muted primary text color for most icons.
    // Dracula theme uses standard secondary_text for contrast.
    return theme['secondary_text'] ?? Colors.grey.shade700;
  }

  // Define UK Pastel Aesthetic for the BottomAppBar
  Color get _pastelBarColor {
    // If Dracula is selected, use its original card color.
    if (_selectedThemeName == 'Dracula') {
      return theme['card']!; 
    }
    
    // For Mint Chocolate, Lemonade, Retro: use a low-contrast theme color
    // ('currentLine' or 'card') for a subtle pastel look.
    if (_selectedThemeName == 'Mint Chocolate') return theme['currentLine']!.withOpacity(0.9);
    if (_selectedThemeName == 'Lemonade') return theme['currentLine']!.withOpacity(0.9);
    if (_selectedThemeName == 'Retro') return theme['currentLine']!.withOpacity(0.9);

    // Default for other themes (Classic UK Pastel Grey-Blue)
    return const Color(0xFFE0E7F5); 
  }

  @override
  void initState() {
    super.initState();
    // Load notes when the screen initializes
    _loadNotesFromHive();
  }

  /// Loads all notes from the Hive box and populates [_notes] and [_notesWithKeys].
  Future<void> _loadNotesFromHive() async {
    // ********************** NO LOGIC CHANGE **********************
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
    // ignore: avoid_print
    printHiveDebugStatus();
    // ********************** END NO LOGIC CHANGE **********************
  }

  /// Finds the unique Hive key associated with a specific NoteModel instance.
  dynamic _getOriginalHiveKey(NoteModel note) {
    // ********************** NO LOGIC CHANGE **********************
    final found = _notesWithKeys.firstWhere(
      (item) =>
          item["note"].title == note.title &&
          item["note"].text == note.text &&
          item["note"].font == note.font,
      orElse: () => {},
    );
    return found["key"];
    // ********************** END NO LOGIC CHANGE **********************
  }

  /// Updates an existing note in the Hive database by its index.
  Future<void> _updateNoteInHive(int hiveIndex, NoteModel updated) async {
    // ********************** NO LOGIC CHANGE **********************
    await notesBox!.putAt(hiveIndex, updated.copyWith());
    // ********************** END NO LOGIC CHANGE **********************
  }

  /// Deletes a note from the Hive database using its unique key.
  Future<void> _deleteNoteFromHiveKey(dynamic hiveKey) async {
    // ********************** NO LOGIC CHANGE **********************
    await notesBox!.delete(hiveKey);
    // ********************** END NO LOGIC CHANGE **********************
  }

  /// Opens a dialog to input a title and select a font for a new note.
  void _openFontAndTitleDialog() {
    final titleController = TextEditingController();
    String selectedFont = _fonts.first;

    // Use Theme-based styling for a smooth transition and aesthetic consistency
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        // UK Professional/Classic/Minimalist UI: Use a slightly elevated card color
        backgroundColor: theme['card'],
        // Smooth, classic rounding
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        // Title Text: Bold, primary text color for classic emphasis
        title: Text(
          'نیا نوٹ بنائیں', // 'Create New Note'
          style: TextStyle(
            fontWeight: FontWeight.w600, // Semi-bold for classic feel
            color: theme['primary_text'],
            fontFamily: 'JameelNooriNastaleeq',
          ),
          textAlign: TextAlign.center,
        ),
        content: Directionality(
          textDirection: TextDirection.rtl, // Right-to-left for Urdu input
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // TextField Styling: Minimalist, low-contrast, filled with 'background'
              TextField(
                controller: titleController,
                textAlign: TextAlign.right,
                style: TextStyle(color: theme['primary_text']),
                decoration: InputDecoration(
                  hintText: 'عنوان درج کریں...', // 'Enter Title...'
                  hintStyle:
                      TextStyle(color: theme['primary_text']!.withOpacity(0.5)),
                  filled: true,
                  // Use a slightly different color for subtle contrast
                  fillColor: theme['background'], 
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12.0, horizontal: 15.0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    // Use 'currentLine' for a subtle, low-contrast border
                    borderSide:
                        BorderSide(color: theme['currentLine']!, width: 1.0),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    // Use 'button' color for a professional, focused accent
                    borderSide:
                        BorderSide(color: theme['button']!, width: 2.0),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              // Font Dropdown Styling: Consistent with TextField
              StatefulBuilder(builder: (context, setInnerState) {
                return DropdownButtonFormField<String>(
                  value: selectedFont,
                  dropdownColor: theme['background'],
                  style: TextStyle(color: theme['primary_text']),
                  decoration: InputDecoration(
                    labelText: 'فونٹ منتخب کریں', // 'Select Font'
                    labelStyle: TextStyle(color: theme['primary_text']),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 12.0, horizontal: 15.0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: theme['currentLine']!, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: theme['currentLine']!, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: theme['button']!, width: 2.0),
                    ),
                  ),
                  // Use the professional icon color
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
            // Low-contrast text button for classic/professional look
            onPressed: () => Navigator.pop(ctx),
            child: Text('منسوخ کریں', // 'Cancel'
                style: TextStyle(color: theme['secondary_text'])),
          ),
          ElevatedButton(
            // Use 'button' color for a clear, professional action
            style: ElevatedButton.styleFrom(
              backgroundColor: theme['button'],
              foregroundColor: theme['text_on_button'],
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              // UK Animation Smooth: Use a slight elevation and subtle splash
              elevation: 4.0,
            ),
            onPressed: () {
              // ********************** NO LOGIC CHANGE **********************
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
                      _loadNotesFromHive();
                    },
                    themeName: _selectedThemeName,
                    theme: theme,
                  ),
                ),
              );
              // ********************** END NO LOGIC CHANGE **********************
            },
            child: const Text('جاری رکھیں'), // 'Continue'
          ),
        ],
      ),
    );
  }

  /// Shows a confirmation dialog before deleting a note.
  Future<void> _confirmDelete(int originalIndex) async {
    // ********************** NO LOGIC CHANGE **********************
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        // UK Professional/Classic UI
        backgroundColor: theme['card'],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(
          'تصدیق کریں', // 'Confirm'
          style:
              TextStyle(color: theme['primary_text'], fontWeight: FontWeight.w600),
        ),
        content: Text(
          'کیا آپ واقعی اس نوٹ کو حذف کرنا چاہتے ہیں؟', // 'Do you really want to delete this note?'
          textAlign: TextAlign.right,
          style: TextStyle(fontSize: 16, color: theme['secondary_text']),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('نہیں', style: TextStyle(color: theme['secondary_text'])), // 'No'
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700, // Strong red for delete
              foregroundColor: Colors.white,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 4.0,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ہاں'), // 'Yes'
          ),
        ],
      ),
    );

    if (result == true) _deleteNoteAt(originalIndex);
    // ********************** END NO LOGIC CHANGE **********************
  }

  /// Deletes a note from Hive and refreshes the list.
  void _deleteNoteAt(int originalIndex) async {
    // ********************** NO LOGIC CHANGE **********************
    if (originalIndex < 0 || originalIndex >= _notes.length) return;

    final note = _notes[originalIndex];
    final hiveKey = _getOriginalHiveKey(note);

    if (hiveKey != null) {
      _deletedNotes.add(note);
      await _deleteNoteFromHiveKey(hiveKey);
    }
    await _loadNotesFromHive();
    // ignore: avoid_print
    printHiveDebugStatus();
    // ********************** END NO LOGIC CHANGE **********************
  }

  /// Displays a modal bottom sheet showing the recently deleted notes.
  void _showDeletedNotes() {
    // UK Animation Smooth: The default showModalBottomSheet has a smooth vertical slide.
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Container(
            padding: const EdgeInsets.all(16),
            height: 400,
            decoration: BoxDecoration(
              // Use a slightly elevated card color for a professional contrast to background
              color: theme['card'], 
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    'حذف شدہ نوٹس', // 'Deleted Notes'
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
                          child: Text('کوئی حذف شدہ نوٹس نہیں ہیں۔', // 'No deleted notes.'
                              style: TextStyle(color: theme['primary_text']!.withOpacity(0.7))))
                      : ListView.builder(
                          itemCount: _deletedNotes.length,
                          itemBuilder: (ctx, index) {
                            final note = _deletedNotes[index];
                            return Card(
                              // Use 'background' for card color inside the 'card' colored modal
                              color: theme['background'],
                              // Smooth rounding and low-contrast elevation
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              child: ListTile(
                                // Title/Text uses Primary/Secondary colors for minimal contrast
                                title: Text(note.title,
                                    style: TextStyle(color: theme['primary_text'], fontWeight: FontWeight.w500)),
                                subtitle: Text(
                                  note.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: theme['secondary_text']!.withOpacity(0.8)),
                                ),
                                trailing: IconButton(
                                  icon: Icon(Icons.close_rounded, // Use a classic close icon
                                      color: Colors.red.shade700),
                                  onPressed: () {
                                    // ********************** NO LOGIC CHANGE **********************
                                    setModalState(() => _deletedNotes.removeAt(index));
                                    // ********************** END NO LOGIC CHANGE **********************
                                  },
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

  // Custom theme selector for the BottomAppBar
  Widget _buildThemeSelector() {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        dropdownColor: theme['background'],
        // Icon uses the professional low-contrast color
        icon: Icon(Icons.palette_outlined, color: _iconColor),
        value: _selectedThemeName,
        onChanged: (newTheme) {
          // UK Animation Smooth: setState triggers smooth transition across the UI
          setState(() => _selectedThemeName = newTheme!);
        },
        items: AppThemes.themes
            .map((t) => DropdownMenuItem(
                  value: t['name'] as String,
                  // Dropdown text uses primary text color
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Text(t['name'] as String,
                        style: TextStyle(
                            color: theme['primary_text'],
                            height: 1.5)),
                  ),
                ))
            .toList(),
      ),
    );
  }


  /// Widget for the custom top search/action bar.
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0, left: 12.0, right: 12.0, bottom: 8.0),
      child: Row(
        children: [
          // Hamburger Menu Icon
          Builder(
            builder: (context) => IconButton(
              // Icon uses the professional low-contrast color
              icon: Icon(Icons.menu_rounded, color: _iconColor), // Changed to rounded for classic feel
              onPressed: () => Scaffold.of(context).openDrawer(),
              splashRadius: 24, // Subtle, smooth splash
            ),
          ),
          const SizedBox(width: 8),
          // Search Text Field (Expanded to fill space)
          Expanded(
            child: TextField(
              style: TextStyle(color: theme['primary_text']),
              decoration: InputDecoration(
                hintText: 'نوٹس تلاش کریں...', // 'Search Notes...'
                hintStyle:
                    TextStyle(color: theme['secondary_text']!.withOpacity(0.7)),
                prefixIcon:
                    // Prefix icon uses secondary text color for low contrast
                    Icon(Icons.search_rounded, color: theme['secondary_text']),
                filled: true,
                // Card color for search field background
                fillColor: theme['card'], 
                contentPadding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 15.0),
                border: OutlineInputBorder(
                  // Smooth, classic rounding
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  // Subtle border using currentLine for low contrast
                  borderSide:
                      BorderSide(color: theme['currentLine']!, width: 1.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  // Professional accent border for focus
                  borderSide:
                      BorderSide(color: theme['button']!, width: 2.0),
                ),
              ),
              // ********************** NO LOGIC CHANGE **********************
              onChanged: (val) => setState(() => _searchQuery = val),
              // ********************** END NO LOGIC CHANGE **********************
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ********************** NO LOGIC CHANGE **********************
    final filteredNotes = _notes
        .where((note) =>
            note.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            note.text.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
    // ********************** END NO LOGIC CHANGE **********************

    return Scaffold(
      backgroundColor: theme['background'],

      // Center FAB with CircularNotchedRectangle for the smooth bottom bar
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        // Use 'button' color for the FAB for a primary action feel
        backgroundColor: theme['button'],
        onPressed: _openFontAndTitleDialog,
        // Circular shape for the FAB
        shape: const CircleBorder(),
        // FAB icon uses 'text_on_button' for maximum contrast against the button color
        child: Icon(Icons.add_rounded, color: theme['text_on_button']), // Changed to rounded
        elevation: 6.0, // Slight elevation for classic look
      ),

      // Custom Bottom Bar with UK Pastel Aesthetic (or Dracula card color)
      bottomNavigationBar: BottomAppBar(
        // UK Pastel aesthetic color or Dracula's theme['card']
        color: _pastelBarColor,
        height: 65,
        // Notched shape for the FAB cutout
        shape: const CircularNotchedRectangle(),
        // Subtle shadow for classic look
        elevation: 4.0, 
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            // Left side: Theme selection (Icon only)
            _buildThemeSelector(),

            // Empty space for the FAB cutout
            const SizedBox(width: 48),

            // Right side: Toggle between Grid and List view
            IconButton(
              // Icon uses the professional low-contrast color
              icon: Icon(_isGrid ? Icons.grid_view_rounded : Icons.view_list_rounded, // Changed to rounded
                  color: _iconColor),
              onPressed: () => setState(() => _isGrid = !_isGrid),
              splashRadius: 24, // Subtle, smooth splash
            ),
          ],
        ),
      ),

      // Drawer for navigation
      drawer: Drawer(
        // Drawer uses card color
        backgroundColor: theme['card'],
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // DrawerHeader uses currentLine for a low-contrast divider/accent
            DrawerHeader(
              decoration: BoxDecoration(color: theme['currentLine']),
              child: Text('Menu',
                  style:
                      TextStyle(color: theme['primary_text'], fontSize: 24, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              // Drawer icons use secondary text color
              leading: Icon(Icons.note_alt_rounded, color: theme['secondary_text']), // Changed to rounded
              title:
                  Text('All Notes', style: TextStyle(color: theme['primary_text'])),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              // Delete icon is an exception for visibility
              leading: Icon(Icons.delete_rounded, color: Colors.red.shade700), // Changed to rounded
              title: Text('Recently Deleted',
                  style: TextStyle(color: theme['primary_text'])),
              // ********************** NO LOGIC CHANGE **********************
              onTap: () {
                Navigator.pop(context);
                _showDeletedNotes();
              },
              // ********************** END NO LOGIC CHANGE **********************
            ),
          ],
        ),
      ),

      // Main Body
      body: Column(
        children: [
          // Custom Search/Action Bar at the top
          _buildTopBar(context),

          // Display filtered notes
          Expanded(
            child: filteredNotes.isEmpty
                ? Center(
                    child: Text('کوئی نوٹس موجود نہیں ہیں۔', // 'No notes found.'
                        style: TextStyle(
                            fontSize: 16,
                            color: theme['secondary_text']!.withOpacity(0.7))), // Using secondary for low contrast
                  )
                : _isGrid
                    // Masonry Grid View
                    ? MasonryGridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        itemCount: filteredNotes.length,
                        itemBuilder: (context, index) {
                          // ********************** NO LOGIC CHANGE **********************
                          final note = filteredNotes[index];
                          final originalIndex = _notes.indexOf(note);
                          // ********************** END NO LOGIC CHANGE **********************

                          return NoteCard(
                            note: note,
                            theme: theme,
                            // UK Animation Smooth: MaterialPageRoute handles smooth transition
                            onTap: () {
                              // ********************** NO LOGIC CHANGE **********************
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
                                          .indexOf(note);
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
                              // ********************** END NO LOGIC CHANGE **********************
                            },
                            onDelete: () => _confirmDelete(originalIndex),
                          );
                        },
                      )
                    // Simple List View
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        itemCount: filteredNotes.length,
                        itemBuilder: (context, index) {
                          // ********************** NO LOGIC CHANGE **********************
                          final note = filteredNotes[index];
                          final originalIndex = _notes.indexOf(note);
                          // ********************** END NO LOGIC CHANGE **********************

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: NoteCard(
                              note: note,
                              theme: theme,
                              // UK Animation Smooth: MaterialPageRoute handles smooth transition
                              onTap: () {
                                // ********************** NO LOGIC CHANGE **********************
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
                                            .indexOf(note);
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
                                // ********************** END NO LOGIC CHANGE **********************
                              },
                              onDelete: () => _confirmDelete(originalIndex),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}