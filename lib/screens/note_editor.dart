import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:speech_to_text/speech_to_text.dart';

// Import for PDF generation
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart' show rootBundle;


// Import for sharing
import 'package:share_plus/share_plus.dart';

import '../models/note_model.dart';

// Define the signature for the onSave callback
typedef NoteSaveCallback = void Function(NoteModel note);

class NoteEditor extends StatefulWidget {
  final String title;
  final String? fontFamily;
  final NoteModel? existingNote;
  final String themeName;
  final Map<String, Color> theme;
  final NoteSaveCallback onSave;

  const NoteEditor({
    Key? key,
    required this.title,
    required this.onSave,
    required this.theme,
    required this.themeName,
    this.fontFamily,
    this.existingNote,
  }) : super(key: key);

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late TextEditingController _titleController;
  late TextEditingController _textController;

  String _fontFamily = '';
  double _fontSize = 18.0;
  late Color _bgColor; // Initialized in initState
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;

  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  bool _isListening = false;
  String _lastWords = '';

  late int _insertionStart;
  late String _initialTextPrefix;
  late String _initialTextSuffix;

  final Map<String, double> _fontSizeMap = {
    'Huge': 30.0,
    'Large': 22.0,
    'Normal': 18.0,
    'Small': 14.0,
    'Tiny': 12.0,
  };

  // Explicitly defining Colors as `const Color` for consistency
  final List<Color> _palette = const [
    Colors.white,
    Color(0xFFFFCC00),
    Color(0xFF5AC8FA),
    Color(0xFF4CDA64),
    Color(0xFFFF9500),
    Color(0xFFFF2D55),
    Color(0xFFAA56C4),
    Color(0xFFD1D1D6),
    Color(0xFF000000),
  ];

  @override
  void initState() {
    super.initState();

    final e = widget.existingNote;
    _titleController = TextEditingController(text: e?.title ?? widget.title);
    _textController = TextEditingController(text: e?.text ?? '');

    _fontFamily = widget.fontFamily ?? (e?.font ?? '');
    _fontSize = e?.size ?? _fontSizeMap['Normal']!;

    // Get the default card color for the CURRENT theme
    final Color defaultCardColor = widget.theme['card'] ?? Colors.white;

    // --- FIX: Ensure saved bgColor is only used if it's a custom color ---
    if (e?.bgColor != null) {
      final bool isCustomColor = _palette.any((color) => color.value == e!.bgColor!.value);

      if (isCustomColor) {
        _bgColor = e!.bgColor!;
      } else {
        _bgColor = defaultCardColor;
      }
    } else {
      _bgColor = defaultCardColor;
    }
    // --- END OF FIX ---

    _isBold = e?.bold ?? false;
    _isItalic = e?.italic ?? false;
    _isUnderline = e?.underline ?? false;

    _initSpeech();
  }

  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize(
      onError: (val) => debugPrint('STT Error: ${val.errorMsg}'),
      onStatus: (val) => debugPrint('STT Status: $val'),
    );
    setState(() {});
  }

  // -------------------------
  // SPEECH LISTENING
  // -------------------------
  void _startListening() async {
    if (_speechEnabled) {
      if (_speechToText.isListening) {
        _speechToText.stop();
      }

      final int currentCursorPosition = _textController.selection.start;

      if (_textController.selection.isCollapsed) {
        _insertionStart = currentCursorPosition;
        _initialTextPrefix = _textController.text.substring(0, _insertionStart);
        _initialTextSuffix = _textController.text.substring(_insertionStart);
      } else {
        _insertionStart = _textController.selection.start;
        _initialTextPrefix =
            _textController.text.substring(0, _textController.selection.start);
        _initialTextSuffix =
            _textController.text.substring(_textController.selection.end);
      }

      // Check for available locales and use a fallback if ur_PK is not available
      List<LocaleName> locales = await _speechToText.locales();
      String localeId = 'ur_PK'; // Default to Urdu (Pakistan)
      if (!locales.any((locale) => locale.localeId == localeId)) {
        // Fallback to a common or default locale if ur_PK is not found
        // In a real app, you might want to prompt the user or use a more robust fallback
        localeId = locales.isNotEmpty ? locales.first.localeId : 'en_US';
        debugPrint('Warning: ur_PK not found. Using $localeId for STT.');
      }
      

      await _speechToText.listen(
        onResult: (result) {
          setState(() {
            _lastWords = result.recognizedWords;

            final String newText =
                _initialTextPrefix + _lastWords + _initialTextSuffix;

            _textController.text = newText;

            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _insertionStart + _lastWords.length),
            );
          });
        },
        localeId: localeId,
        onDevice: false,
      );

      setState(() {
        _isListening = true;
        _lastWords = '...';
      });
    }
  }

  void _stopListening() async {
    if (_isListening) {
      await _speechToText.stop();
      setState(() {
        _isListening = false;
        _lastWords = '';
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    _speechToText.cancel();
    super.dispose();
  }

  Color _computeTextColor(Color bg) {
    return bg.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  }

  // -----------------------------------------
  // SHARE NOTE FUNCTION
  // -----------------------------------------
  void _shareNote() {
    final noteTitle =
        _titleController.text.trim().isEmpty ? 'Untitled' : _titleController.text.trim();
    final noteText = _textController.text;

    if (noteTitle.isEmpty && noteText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note is empty, nothing to share.')),
      );
      return;
    }

    final String shareContent = '$noteTitle\n\n$noteText';

    // Use the share_plus package to open the native sharing dialogue
    Share.share(
      shareContent,
      subject: noteTitle, // Used for email subject lines
    );
  }

  // -----------------------------------------
  // SAVE AS PDF FUNCTION
  // -----------------------------------------
  void _saveAsPdf() async {
    final noteTitle =
        _titleController.text.trim().isEmpty ? 'Untitled' : _titleController.text.trim();
    final noteText = _textController.text;

    if (noteText.isEmpty && noteTitle == 'Untitled') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note is empty, cannot create PDF.')),
      );
      return;
    }

    // 1. Create a PDF document
    final pdf = pw.Document();

    // IMPORTANT: Ensure 'assets/fonts/Nafees Regular.ttf' is correctly added 
    // to pubspec.yaml and exists in your project. This is crucial for Urdu/Arabic text.
    final fontData = await rootBundle.load('assets/fonts/Nafees Regular.ttf');
    final ttf = pw.Font.ttf(fontData);

    final defaultStyle = pw.TextStyle(
      font: ttf,
      fontSize: 14.0,
      color: PdfColor.fromInt(Colors.black.value),
    );

    // 2. Add content to the PDF
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Title
              pw.Text(
                noteTitle,
                style: defaultStyle.copyWith(
                  fontSize: 24.0,
                  fontWeight: pw.FontWeight.bold,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 10),
              // Body Text
              pw.Text(
                noteText,
                style: defaultStyle.copyWith(
                  fontSize: _fontSize,
                  fontWeight: _isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  fontStyle: _isItalic ? pw.FontStyle.italic : pw.FontStyle.normal,
                  decoration: _isUnderline ? pw.TextDecoration.underline : pw.TextDecoration.none,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
            ],
          );
        },
      ),
    );

    // 3. Share the generated PDF bytes
    try {
      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: '$noteTitle.pdf',
      );
    } catch (e) {
      // Handle potential errors (e.g., no share app found, font error)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating or sharing PDF: ${e.toString()}')),
      );
    }
  }

  // -----------------------------------------
  // HIVE SAVE LOGIC
  // -----------------------------------------
  void _saveAndExit() async {
    if (_isListening) _stopListening();

    final note = NoteModel(
      title: _titleController.text.trim().isEmpty
          ? 'Untitled'
          : _titleController.text.trim(),
      text: _textController.text,
      font: _fontFamily,
      bold: _isBold,
      italic: _isItalic,
      underline: _isUnderline,
      size: _fontSize,
      // We rely on initState logic to correctly determine the bgColor on load
      bgColor: _bgColor, 
    );

    final box = Hive.box<NoteModel>('notesBox');

    if (widget.existingNote == null) {
      await box.add(note); // NEW NOTE
    } else {
      widget.existingNote!
        ..title = note.title
        ..text = note.text
        ..font = note.font
        ..bold = note.bold
        ..italic = note.italic
        ..underline = note.underline
        ..size = note.size
        ..bgColorValue = note.bgColorValue;

      await widget.existingNote!.save(); // UPDATE EXISTING NOTE
    }

    widget.onSave(note);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<bool> _onWillPop() async {
    _saveAndExit();
    return false;
  }

  void _toggleBold() => setState(() => _isBold = !_isBold);
  void _toggleItalic() => setState(() => _isItalic = !_isItalic);
  void _toggleUnderline() => setState(() => _isUnderline = !_isUnderline);

  Future<void> _editTitleDialog() async {
    final tCtrl = TextEditingController(text: _titleController.text);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.theme['background'],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit title',
          style: TextStyle(color: widget.theme['primary_text']),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 200),
          child: TextField(
            controller: tCtrl,
            decoration: InputDecoration(
              hintText: 'Title (you can press Enter)',
              hintStyle: TextStyle(
                color: (widget.theme['primary_text'] ?? Colors.black)
                    .withOpacity(0.5),
              ),
            ),
            style: TextStyle(color: widget.theme['primary_text']),
            autofocus: true,
            keyboardType: TextInputType.multiline,
            maxLines: null,
          ),
        ),
        actions: [
          TextButton(
            child: Text('Cancel',
                style: TextStyle(color: widget.theme['button'])),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: widget.theme['button']),
            child: Text('Save',
                style:
                    TextStyle(color: widget.theme['text_on_button'])),
            onPressed: () {
              _titleController.text = tCtrl.text;
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );

    setState(() {});
  }

  Widget _toolbarButton({
    IconData? icon,
    bool isSelected = false,
    required VoidCallback onTap,
    bool isEnabled = true,
  }) {
    final theme = widget.theme;
    final primaryText = theme['primary_text'] ?? Colors.black;
    final color =
        isEnabled ? primaryText : primaryText.withOpacity(0.3);

    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? theme['button']?.withOpacity(0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isSelected
                  ? (theme['button'] ?? primaryText)
                  : Colors.transparent),
        ),
        child: Icon(
          icon,
          color: isSelected
              ? (theme['button'] ?? primaryText)
              : color,
        ),
      ),
    );
  }

  Widget _fontSizeDropdown(Color primaryText, Map<String, Color> theme) {
    return DropdownButtonHideUnderline(
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: theme['currentLine']?.withOpacity(0.3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: DropdownButton<String>(
          value: _fontSizeMap.entries
              .firstWhere((e) => e.value == _fontSize,
                  orElse: () =>
                      MapEntry('Normal', _fontSizeMap['Normal']!))
              .key,
          items: _fontSizeMap.keys.map((k) {
            return DropdownMenuItem(
              value: k,
              child: Text(
                k,
                style:
                    TextStyle(color: primaryText, fontSize: 16),
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _fontSize = _fontSizeMap[val]!);
            }
          },
          dropdownColor: theme['card'],
          icon: Icon(Icons.text_fields, color: primaryText),
        ),
      ),
    );
  }

  // New widget for the background color picker in the toolbar
  Widget _toolbarColorPicker(Color primaryText) {
    return _toolbarButton(
      icon: Icons.palette,
      onTap: () => _showBgColorPicker(context),
    );
  }

  void _showBgColorPicker(BuildContext context) {
    final theme = widget.theme;
    showModalBottomSheet(
      context: context,
      backgroundColor: theme['background'],
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
          child: Wrap(
            spacing: 18,
            runSpacing: 18,
            children: _palette.map((c) {
              final isSelected = _bgColor == c;
              return GestureDetector(
                onTap: () {
                  setState(() => _bgColor = c);
                  Navigator.of(ctx).pop();
                },
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                              color: theme['button'] ?? Colors.blue,
                              width: 3,
                          )
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      )
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
  
  // -----------------------------------------
  // MORE OPTIONS POPUP MENU
  // -----------------------------------------
  Widget _buildMoreOptions(Color primaryText) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: primaryText),
      onSelected: (value) {
        if (value == 'pdf') {
          _saveAsPdf();
        } else if (value == 'share') {
          _shareNote();
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'pdf',
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf, color: primaryText),
              const SizedBox(width: 8),
              Text('Save as PDF', style: TextStyle(color: primaryText)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'share',
          child: Row(
            children: [
              Icon(Icons.share, color: primaryText),
              const SizedBox(width: 8),
              Text('Share Note', style: TextStyle(color: primaryText)),
            ],
          ),
        ),
      ],
      color: widget.theme['card'], // Background color of the popup menu
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bg = theme['background'] ?? Colors.white;
    final cardColor = _bgColor;
    final primaryText = theme['primary_text'] ?? Colors.black;
    final computedTextColor = _computeTextColor(cardColor);

    return Directionality(
      // Apply RTL directionality to the entire screen for Urdu/Arabic text
      textDirection: TextDirection.rtl,
      child: WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: theme['currentLine'],
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: primaryText),
              onPressed: _saveAndExit,
            ),
            title: Text(
              'Edit note',
              style: TextStyle(color: primaryText),
            ),
            actions: [
              // 1. Swapped Order: More Options (was rightmost, now 2nd to right)
              _buildMoreOptions(primaryText), 
              // 2. Swapped Order: Save (was 2nd to right, now rightmost)
              IconButton(
                icon: Icon(Icons.save,
                    color: theme['text_on_button']),
                onPressed: _saveAndExit,
              ),
              // REMOVED: Color Picker is now in the toolbar
              // IconButton(
              //   icon: Icon(Icons.palette, color: primaryText),
              //   onPressed: () => _showBgColorPicker(context),
              // ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                GestureDetector(
                  onTap: _editTitleDialog,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _titleController.text.isEmpty
                                ? 'Untitled'
                                : _titleController.text,
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              fontFamily: _fontFamily.isNotEmpty
                                  ? _fontFamily
                                  : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.edit,
                            color: primaryText, size: 20),
                      ],
                    ),
                  ),
                ),

                // START: Tool Bar with new Color Picker
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      _fontSizeDropdown(primaryText, theme),
                      const SizedBox(width: 12),
                      
                      // NEW: Color Picker added to the toolbar
                      _toolbarColorPicker(primaryText),
                      const SizedBox(width: 12),

                      _toolbarButton(
                          icon: Icons.format_bold,
                          isSelected: _isBold,
                          onTap: _toggleBold),
                      const SizedBox(width: 8),

                      _toolbarButton(
                          icon: Icons.format_italic,
                          isSelected: _isItalic,
                          onTap: _toggleItalic),
                      const SizedBox(width: 8),

                      _toolbarButton(
                          icon: Icons.format_underline,
                          isSelected: _isUnderline,
                          onTap: _toggleUnderline),
                      const SizedBox(width: 12),

                      _toolbarButton(
                        icon: _isListening ? Icons.mic_off : Icons.mic,
                        isSelected: _isListening,
                        onTap: _isListening ? _stopListening : _startListening,
                        isEnabled: _speechEnabled,
                      ),
                    ],
                  ),
                ),
                // END: Tool Bar with new Color Picker

                const SizedBox(height: 10),

                Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: TextField(
                              controller: _textController,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              textAlign: TextAlign.right, // Align text to the right for RTL languages
                              style: TextStyle(
                                color: computedTextColor,
                                fontSize: _fontSize,
                                fontFamily: _fontFamily.isNotEmpty
                                    ? _fontFamily
                                    : null,
                                fontWeight:
                                    _isBold ? FontWeight.bold : FontWeight.normal,
                                fontStyle:
                                    _isItalic ? FontStyle.italic : FontStyle.normal,
                                decoration: _isUnderline
                                    ? TextDecoration.underline
                                    : TextDecoration.none,
                                height: 1.4,
                              ),
                              decoration: InputDecoration.collapsed(
                                hintText: 'یہاں اپنا نوٹ لکھیں...',
                                hintStyle: TextStyle(
                                  color: computedTextColor.withOpacity(0.6),
                                ),
                              ),
                            ),
                          ),
                        ),

                        if (_isListening)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Chip(
                              backgroundColor: theme['button']?.withOpacity(0.9),
                              label: Text(
                                _lastWords.isEmpty
                                    ? 'Listening...'
                                    : _lastWords,
                                style: TextStyle(
                                  color: theme['text_on_button'],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              avatar: Icon(Icons.mic,
                                  color: theme['text_on_button'], size: 20),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}







import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:speech_to_text/speech_to_text.dart';

// Import for PDF generation
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart' show rootBundle;


// Import for sharing
import 'package:share_plus/share_plus.dart';

import '../models/note_model.dart';

// Define the signature for the onSave callback
typedef NoteSaveCallback = void Function(NoteModel note);

class NoteEditor extends StatefulWidget {
  final String title;
  final String? fontFamily;
  final NoteModel? existingNote;
  final String themeName;
  final Map<String, Color> theme;
  final NoteSaveCallback onSave;

  const NoteEditor({
    Key? key,
    required this.title,
    required this.onSave,
    required this.theme,
    required this.themeName,
    this.fontFamily,
    this.existingNote,
  }) : super(key: key);

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late TextEditingController _titleController;
  late TextEditingController _textController;

  String _fontFamily = '';
  double _fontSize = 18.0;
  Color _bgColor = Colors.white;
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;

  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  bool _isListening = false;
  String _lastWords = '';

  late int _insertionStart;
  late String _initialTextPrefix;
  late String _initialTextSuffix;

  final Map<String, double> _fontSizeMap = {
    'Huge': 30.0,
    'Large': 22.0,
    'Normal': 18.0,
    'Small': 14.0,
    'Tiny': 12.0,
  };

  final List<Color> _palette = [
    Colors.white,
    Color(0xFFFFCC00),
    Color(0xFF5AC8FA),
    Color(0xFF4CDA64),
    Color(0xFFFF9500),
    Color(0xFFFF2D55),
    Color(0xFFAA56C4),
    Color(0xFFD1D1D6),
    Color(0xFF000000),
  ];

  @override
  void initState() {
    super.initState();

    final e = widget.existingNote;
    _titleController = TextEditingController(text: e?.title ?? widget.title);
    _textController = TextEditingController(text: e?.text ?? '');

    _fontFamily = widget.fontFamily ?? (e?.font ?? '');
    _fontSize = e?.size ?? _fontSizeMap['Normal']!;
    _bgColor = e?.bgColor ?? (widget.theme['card'] ?? Colors.white);

    _isBold = e?.bold ?? false;
    _isItalic = e?.italic ?? false;
    _isUnderline = e?.underline ?? false;

    _initSpeech();
  }

  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize(
      onError: (val) => print('STT Error: ${val.errorMsg}'),
      onStatus: (val) => print('STT Status: $val'),
    );
    setState(() {});
  }

  // -------------------------
  // SPEECH LISTENING
  // -------------------------
  void _startListening() async {
    if (_speechEnabled) {
      if (_speechToText.isListening) {
        _speechToText.stop();
      }

      final int currentCursorPosition = _textController.selection.start;

      if (_textController.selection.isCollapsed) {
        _insertionStart = currentCursorPosition;
        _initialTextPrefix = _textController.text.substring(0, _insertionStart);
        _initialTextSuffix = _textController.text.substring(_insertionStart);
      } else {
        _insertionStart = _textController.selection.start;
        _initialTextPrefix =
            _textController.text.substring(0, _textController.selection.start);
        _initialTextSuffix =
            _textController.text.substring(_textController.selection.end);
      }

      await _speechToText.listen(
        onResult: (result) {
          setState(() {
            _lastWords = result.recognizedWords;

            final String newText =
                _initialTextPrefix + _lastWords + _initialTextSuffix;

            _textController.text = newText;

            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _insertionStart + _lastWords.length),
            );
          });
        },
        localeId: 'ur_PK',
        onDevice: false,
      );

      setState(() {
        _isListening = true;
        _lastWords = '...';
      });
    }
  }

  void _stopListening() async {
    if (_isListening) {
      await _speechToText.stop();
      setState(() {
        _isListening = false;
        _lastWords = '';
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    _speechToText.cancel();
    super.dispose();
  }

  Color _computeTextColor(Color bg) {
    return bg.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  }

  // -----------------------------------------
  // NEW: SHARE NOTE FUNCTION
  // -----------------------------------------
  void _shareNote() {
    final noteTitle =
        _titleController.text.trim().isEmpty ? 'Untitled' : _titleController.text.trim();
    final noteText = _textController.text;

    if (noteTitle.isEmpty && noteText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Note is empty, nothing to share.')),
      );
      return;
    }

    final String shareContent = '$noteTitle\n\n$noteText';

    // Use the share_plus package to open the native sharing dialogue
    Share.share(
      shareContent,
      subject: noteTitle, // Used for email subject lines
    );
  }

  // -----------------------------------------
  // NEW: SAVE AS PDF FUNCTION
  // -----------------------------------------
  void _saveAsPdf() async {
    final noteTitle =
        _titleController.text.trim().isEmpty ? 'Untitled' : _titleController.text.trim();
    final noteText = _textController.text;

    if (noteText.isEmpty && noteTitle == 'Untitled') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Note is empty, cannot create PDF.')),
      );
      return;
    }

    // 1. Create a PDF document
    final pdf = pw.Document();

    // Use a basic font to ensure it works on most systems
final fontData = await rootBundle.load('assets/fonts/Nafees Regular.ttf');
final ttf = pw.Font.ttf(fontData);

    final defaultStyle = pw.TextStyle(
      font: ttf,
      fontSize: 14.0,
      color: PdfColor.fromInt(Colors.black.value),
    );

    // 2. Add content to the PDF
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Title
              pw.Text(
                noteTitle,
                style: defaultStyle.copyWith(
                  fontSize: 24.0,
                  fontWeight: pw.FontWeight.bold,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 10),
              // Body Text
              pw.Text(
                noteText,
                style: defaultStyle.copyWith(
                  fontSize: _fontSize,
                  fontWeight: _isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  fontStyle: _isItalic ? pw.FontStyle.italic : pw.FontStyle.normal,
                  decoration: _isUnderline ? pw.TextDecoration.underline : pw.TextDecoration.none,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
            ],
          );
        },
      ),
    );

    // 3. Share the generated PDF bytes
    try {
      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: '$noteTitle.pdf',
      );
    } catch (e) {
      // Handle potential errors (e.g., no share app found)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating or sharing PDF: ${e.toString()}')),
      );
    }
  }

  // -----------------------------------------
  // HIVE SAVE LOGIC
  // -----------------------------------------
  void _saveAndExit() async {
    if (_isListening) _stopListening();

    final note = NoteModel(
      title: _titleController.text.trim().isEmpty
          ? 'Untitled'
          : _titleController.text.trim(),
      text: _textController.text,
      font: _fontFamily,
      bold: _isBold,
      italic: _isItalic,
      underline: _isUnderline,
      size: _fontSize,
      bgColor: _bgColor,
    );

    final box = Hive.box<NoteModel>('notesBox');

    if (widget.existingNote == null) {
      await box.add(note); // NEW NOTE
    } else {
      widget.existingNote!
        ..title = note.title
        ..text = note.text
        ..font = note.font
        ..bold = note.bold
        ..italic = note.italic
        ..underline = note.underline
        ..size = note.size
        ..bgColorValue = note.bgColorValue;

      await widget.existingNote!.save(); // UPDATE EXISTING NOTE
    }

    widget.onSave(note);
    Navigator.of(context).pop();
  }

  Future<bool> _onWillPop() async {
    _saveAndExit();
    return false;
  }

  void _toggleBold() => setState(() => _isBold = !_isBold);
  void _toggleItalic() => setState(() => _isItalic = !_isItalic);
  void _toggleUnderline() => setState(() => _isUnderline = !_isUnderline);

  Future<void> _editTitleDialog() async {
    final tCtrl = TextEditingController(text: _titleController.text);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.theme['background'],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit title',
          style: TextStyle(color: widget.theme['primary_text']),
        ),
        content: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: 200),
          child: TextField(
            controller: tCtrl,
            decoration: InputDecoration(
              hintText: 'Title (you can press Enter)',
              hintStyle: TextStyle(
                color: (widget.theme['primary_text'] ?? Colors.black)
                    .withOpacity(0.5),
              ),
            ),
            style: TextStyle(color: widget.theme['primary_text']),
            autofocus: true,
            keyboardType: TextInputType.multiline,
            maxLines: null,
          ),
        ),
        actions: [
          TextButton(
            child: Text('Cancel',
                style: TextStyle(color: widget.theme['button'])),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: widget.theme['button']),
            child: Text('Save',
                style:
                    TextStyle(color: widget.theme['text_on_button'])),
            onPressed: () {
              _titleController.text = tCtrl.text;
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );

    setState(() {});
  }

  Widget _toolbarButton({
    IconData? icon,
    bool isSelected = false,
    required VoidCallback onTap,
    bool isEnabled = true,
  }) {
    final theme = widget.theme;
    final primaryText = theme['primary_text'] ?? Colors.black;
    final color =
        isEnabled ? primaryText : primaryText.withOpacity(0.3);

    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      child: Container(
        padding:
            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? theme['button']?.withOpacity(0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isSelected
                  ? (theme['button'] ?? primaryText)
                  : Colors.transparent),
        ),
        child: Icon(
          icon,
          color: isSelected
              ? (theme['button'] ?? primaryText)
              : color,
        ),
      ),
    );
  }

  Widget _fontSizeDropdown(Color primaryText, Map<String, Color> theme) {
    return DropdownButtonHideUnderline(
      child: Container(
        padding:
            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: theme['currentLine']?.withOpacity(0.3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: DropdownButton<String>(
          value: _fontSizeMap.entries
              .firstWhere((e) => e.value == _fontSize,
                  orElse: () =>
                      MapEntry('Normal', _fontSizeMap['Normal']!))
              .key,
          items: _fontSizeMap.keys.map((k) {
            return DropdownMenuItem(
              value: k,
              child: Text(
                k,
                style:
                    TextStyle(color: primaryText, fontSize: 16),
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _fontSize = _fontSizeMap[val]!);
            }
          },
          dropdownColor: theme['card'],
          icon: Icon(Icons.text_fields, color: primaryText),
        ),
      ),
    );
  }

  void _showBgColorPicker(BuildContext context) {
    final theme = widget.theme;
    showModalBottomSheet(
      context: context,
      backgroundColor: theme['background'],
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 20, horizontal: 18),
          child: Wrap(
            spacing: 18,
            runSpacing: 18,
            children: _palette.map((c) {
              final isSelected = _bgColor == c;
              return GestureDetector(
                onTap: () {
                  setState(() => _bgColor = c);
                  Navigator.of(ctx).pop();
                },
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: theme['button'] ?? Colors.blue,
                            width: 3,
                          )
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.12),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      )
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
  
  // -----------------------------------------
  // NEW: MORE OPTIONS POPUP MENU
  // -----------------------------------------
  Widget _buildMoreOptions(Color primaryText) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: primaryText),
      onSelected: (value) {
        if (value == 'pdf') {
          _saveAsPdf();
        } else if (value == 'share') {
          _shareNote();
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'pdf',
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf, color: primaryText),
              SizedBox(width: 8),
              Text('Save as PDF', style: TextStyle(color: primaryText)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'share',
          child: Row(
            children: [
              Icon(Icons.share, color: primaryText),
              SizedBox(width: 8),
              Text('Share Note', style: TextStyle(color: primaryText)),
            ],
          ),
        ),
      ],
      color: widget.theme['card'], // Background color of the popup menu
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bg = theme['background'] ?? Colors.white;
    final cardColor = _bgColor;
    final primaryText = theme['primary_text'] ?? Colors.black;
    final computedTextColor = _computeTextColor(cardColor);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: theme['currentLine'],
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: primaryText),
              onPressed: _saveAndExit,
            ),
            title: Text(
              'Edit note',
              style: TextStyle(color: primaryText),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.palette, color: primaryText),
                onPressed: () => _showBgColorPicker(context),
              ),
              IconButton(
                icon: Icon(Icons.save,
                    color: theme['text_on_button']),
                onPressed: _saveAndExit,
              ),
              // NEW: Add the More Options button
              _buildMoreOptions(primaryText), 
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                GestureDetector(
                  onTap: _editTitleDialog,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _titleController.text.isEmpty
                                ? 'Untitled'
                                : _titleController.text,
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              fontFamily: _fontFamily.isNotEmpty
                                  ? _fontFamily
                                  : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.edit,
                            color: primaryText, size: 20),
                      ],
                    ),
                  ),
                ),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      _fontSizeDropdown(primaryText, theme),
                      SizedBox(width: 12),

                      _toolbarButton(
                          icon: Icons.format_bold,
                          isSelected: _isBold,
                          onTap: _toggleBold),
                      SizedBox(width: 8),

                      _toolbarButton(
                          icon: Icons.format_italic,
                          isSelected: _isItalic,
                          onTap: _toggleItalic),
                      SizedBox(width: 8),

                      _toolbarButton(
                          icon: Icons.format_underline,
                          isSelected: _isUnderline,
                          onTap: _toggleUnderline),
                      SizedBox(width: 12),

                      _toolbarButton(
                        icon: _isListening ? Icons.mic_off : Icons.mic,
                        isSelected: _isListening,
                        onTap: _isListening ? _stopListening : _startListening,
                        isEnabled: _speechEnabled,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 10),

                Expanded(
                  child: Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12),
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 8,
                                offset: Offset(0, 4),
                              )
                            ],
                          ),
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(16),
                            child: TextField(
                              controller: _textController,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: computedTextColor,
                                fontSize: _fontSize,
                                fontFamily: _fontFamily.isNotEmpty
                                    ? _fontFamily
                                    : null,
                                fontWeight:
                                    _isBold ? FontWeight.bold : FontWeight.normal,
                                fontStyle:
                                    _isItalic ? FontStyle.italic : FontStyle.normal,
                                decoration: _isUnderline
                                    ? TextDecoration.underline
                                    : TextDecoration.none,
                                height: 1.4,
                              ),
                              decoration: InputDecoration.collapsed(
                                hintText: 'یہاں اپنا نوٹ لکھیں...',
                                hintStyle: TextStyle(
                                  color: computedTextColor.withOpacity(0.6),
                                ),
                              ),
                            ),
                          ),
                        ),

                        if (_isListening)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Chip(
                              backgroundColor: theme['button']?.withOpacity(0.9),
                              label: Text(
                                _lastWords.isEmpty
                                    ? 'Listening...'
                                    : _lastWords,
                                style: TextStyle(
                                  color: theme['text_on_button'],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              avatar: Icon(Icons.mic,
                                  color: theme['text_on_button'], size: 20),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}