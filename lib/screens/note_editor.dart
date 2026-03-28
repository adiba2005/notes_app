import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Required for status bar control
import 'package:hive/hive.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:share_plus/share_plus.dart';
import '../models/note_model.dart';

typedef NoteSaveCallback = void Function(NoteModel note);

class NoteEditor extends StatefulWidget {
  final String title;
  final String? fontFamily;
  final NoteModel? existingNote;
  final String themeName;
  final Map<String, Color> theme;
  final NoteSaveCallback onSave;

  const NoteEditor({
    super.key,
    required this.title,
    required this.onSave,
    required this.theme,
    required this.themeName,
    this.fontFamily,
    this.existingNote,
  });

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late TextEditingController _titleController;
  late TextEditingController _textController;

  String _fontFamily = '';
  double _fontSize = 18.0;
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;
  TextAlign _textAlign = TextAlign.right; 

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

  @override
  void initState() {
    super.initState();

    final e = widget.existingNote;
    _titleController = TextEditingController(text: e?.title ?? widget.title);
    _textController = TextEditingController(text: e?.text ?? '');

    _fontFamily = widget.fontFamily ?? (e?.font ?? '');
    _fontSize = e?.size ?? _fontSizeMap['Normal']!;

    _isBold = e?.bold ?? false;
    _isItalic = e?.italic ?? false;
    _isUnderline = e?.underline ?? false;

    _initSpeech();
  }

  void _initSpeech() async {
    try {
      _speechEnabled = await _speechToText.initialize(
        onError: (val) => print('STT Error: ${val.errorMsg}'),
        onStatus: (val) => print('STT Status: $val'),
      );
    } catch (e) {
      _speechEnabled = false;
      print("Speech initialization failed: $e");
    }
    if (mounted) setState(() {});
  }

  void _startListening() async {
    if (_speechEnabled) {
      if (_speechToText.isListening) {
        _speechToText.stop();
      }

      final String fullText = _textController.text;
      final int textLength = fullText.length;
      final int currentCursorPosition = _textController.selection.start;

      int safeCursorPosition = currentCursorPosition.clamp(0, textLength);

      if (_textController.selection.isCollapsed) {
        _insertionStart = safeCursorPosition;
        _initialTextPrefix = fullText.substring(0, _insertionStart);
        _initialTextSuffix = fullText.substring(_insertionStart);
      } else {
        final int selectionStart = _textController.selection.start.clamp(0, textLength);
        final int selectionEnd = _textController.selection.end.clamp(0, textLength);

        _insertionStart = selectionStart;
        _initialTextPrefix = fullText.substring(0, selectionStart);
        _initialTextSuffix = fullText.substring(selectionEnd);
      }

      await _speechToText.listen(
        onResult: (result) {
          setState(() {
            final spoken = result.recognizedWords.trim();
            if (spoken.isEmpty) return;
            _lastWords = spoken;
            final String newText = _initialTextPrefix + spoken + _initialTextSuffix;
            _textController.text = newText;
            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _insertionStart + spoken.length),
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

  void _shareNote() {
    final noteTitle = _titleController.text.trim().isEmpty ? 'Untitled' : _titleController.text.trim();
    final noteText = _textController.text;
    if (noteTitle.isEmpty && noteText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Note is empty, nothing to share.')));
      return;
    }
    final String shareContent = '$noteTitle\n\n$noteText';
    Share.share(shareContent, subject: noteTitle);
  }

  void _saveAndExit() async {
    if (_isListening) _stopListening();

    final note = NoteModel(
      id: widget.existingNote?.id ?? NoteModel.generateId(), 
      title: _titleController.text.trim().isEmpty ? 'Untitled' : _titleController.text.trim(),
      text: _textController.text,
      font: _fontFamily,
      bold: _isBold,
      italic: _isItalic,
      underline: _isUnderline,
      size: _fontSize,
      bgColor: widget.theme['card'] ?? Colors.white,
    );

    final box = Hive.box<NoteModel>('notesBox');

    if (widget.existingNote == null) {
      await box.put(note.id, note);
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
      await widget.existingNote!.save();
    }

    widget.onSave(note);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<bool> _onWillPop() async {
    _saveAndExit();
    return false;
  }

  Future<void> _editTitleDialog() async {
    final tCtrl = TextEditingController(text: _titleController.text);
    tCtrl.selection = TextSelection.fromPosition(TextPosition(offset: tCtrl.text.length));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.theme['background'],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit title', style: TextStyle(color: widget.theme['primary_text'])),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 200),
          child: TextField(
            controller: tCtrl,
            autofocus: true,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: TextStyle(color: widget.theme['primary_text']),
            keyboardType: TextInputType.multiline,
            maxLines: null,
            decoration: InputDecoration(
              hintText: 'عنوان لکھیں...',
              hintStyle: TextStyle(color: (widget.theme['primary_text'] ?? Colors.black).withOpacity(0.5)),
              hintTextDirection: TextDirection.rtl,
            ),
          ),
        ),
        actions: [
          TextButton(
            child: Text('Cancel', style: TextStyle(color: widget.theme['button'])), 
            onPressed: () => Navigator.of(ctx).pop()
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: widget.theme['button']),
            child: Text('Save', style: TextStyle(color: widget.theme['text_on_button'])),
            onPressed: () {
              setState(() {
                _titleController.text = tCtrl.text;
              });
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFontSizeAction(Color primaryText, Map<String, Color> theme) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.format_size, color: primaryText, size: 26), // Larger for mobile touch
      tooltip: "Font Size",
      onSelected: (String val) {
        setState(() => _fontSize = _fontSizeMap[val]!);
      },
      color: theme['card'],
      itemBuilder: (BuildContext context) {
        return _fontSizeMap.keys.map((String key) {
          return PopupMenuItem<String>(
            value: key,
            child: Text(
              key,
              style: TextStyle(
                color: primaryText,
                fontWeight: _fontSize == _fontSizeMap[key] ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        }).toList();
      },
    );
  }

  Widget _buildTextAlignAction(Color iconColor) {
    return PopupMenuButton<TextAlign>(
      icon: Icon(
        _textAlign == TextAlign.left ? Icons.format_align_left :
        _textAlign == TextAlign.center ? Icons.format_align_center : Icons.format_align_right,
        color: iconColor, 
        size: 26 // Larger for mobile touch
      ),
      onSelected: (TextAlign val) {
        setState(() => _textAlign = val);
      },
      color: widget.theme['card'],
      itemBuilder: (context) => [
        PopupMenuItem(
          value: TextAlign.left,
          child: Row(children: [Icon(Icons.format_align_left, color: iconColor), const SizedBox(width: 8), const Text("Left")]),
        ),
        PopupMenuItem(
          value: TextAlign.center,
          child: Row(children: [Icon(Icons.format_align_center, color: iconColor), const SizedBox(width: 8), const Text("Center")]),
        ),
        PopupMenuItem(
          value: TextAlign.right,
          child: Row(children: [Icon(Icons.format_align_right, color: iconColor), const SizedBox(width: 8), const Text("Right")]),
        ),
      ],
    );
  }

  Widget _buildMoreOptions(Color primaryText) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: primaryText, size: 26), // Larger for mobile touch
      onSelected: (value) {
        if (value == 'share') { _shareNote(); }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'share', 
          child: Row(
            children: [
              Icon(Icons.share, color: primaryText), 
              const SizedBox(width: 8), 
              Text('Share Note', style: TextStyle(color: primaryText))
            ]
          )
        ),
      ],
      color: widget.theme['card'],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bool isOceanSand = widget.themeName == 'Ocean Sand' || widget.themeName == 'OceanSand';
    
    final Color appBarBg = isOceanSand 
        ? const Color(0xFF0B1957) 
        : (theme['currentLine'] ?? Colors.grey[200]!);
        
    final Color editorBg = isOceanSand 
        ? const Color(0xFFE6D8C7) 
        : (theme['card'] ?? Colors.white);
        
    final Color appBarIcons = isOceanSand ? Colors.white : (theme['primary_text'] ?? Colors.black);
    final Color bodyText = _computeTextColor(editorBg);

    // Dynamic Status Bar brightness adjustment for pale themes
    Brightness statusBarBrightness = appBarBg.computeLuminance() > 0.5 
        ? Brightness.light // Dark icons for light background
        : Brightness.dark;  // Light icons for dark background

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent, // Make it blend with AppBar
        statusBarIconBrightness: statusBarBrightness == Brightness.light ? Brightness.dark : Brightness.light,
        statusBarBrightness: statusBarBrightness,
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: WillPopScope(
          onWillPop: _onWillPop,
          child: Scaffold(
            backgroundColor: editorBg, 
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: AppBar(
                  elevation: 2,
                  backgroundColor: appBarBg,
                  leading: IconButton(
                    icon: Icon(Icons.arrow_back, color: appBarIcons, size: 26), 
                    onPressed: _saveAndExit
                  ),
                  title: GestureDetector(
                    onTap: _editTitleDialog,
                    child: Text(
                      _titleController.text.isEmpty ? 'Untitled' : _titleController.text,
                      style: TextStyle(
                        color: appBarIcons, 
                        fontSize: 18, 
                        fontWeight: FontWeight.normal, 
                        fontFamily: _fontFamily.isNotEmpty ? _fontFamily : null
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  actions: [
                    _buildTextAlignAction(appBarIcons),
                    IconButton(
                      icon: Icon(_isListening ? Icons.mic_off : Icons.mic, 
                          size: 26,
                          color: _isListening ? Colors.red : appBarIcons),
                      onPressed: _speechEnabled ? (_isListening ? _stopListening : _startListening) : null,
                    ),
                    _buildFontSizeAction(appBarIcons, theme), 
                    _buildMoreOptions(appBarIcons), 
                  ],
                ),
              ),
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Stack(
                  children: [
                    TextField(
                      controller: _textController,
                      maxLines: null,
                      expands: true,
                      // Enables smooth physics-based scrolling for mobile
                      scrollPhysics: const BouncingScrollPhysics(), 
                      keyboardType: TextInputType.multiline,
                      textAlign: _textAlign, 
                      style: TextStyle(
                        color: bodyText,
                        fontSize: _fontSize,
                        fontFamily: _fontFamily.isNotEmpty ? _fontFamily : null,
                        fontWeight: _isBold ? FontWeight.bold : FontWeight.normal,
                        fontStyle: _isItalic ? FontStyle.italic : FontStyle.normal,
                        decoration: _isUnderline ? TextDecoration.underline : TextDecoration.none,
                        height: 1.4,
                      ),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                        border: InputBorder.none,
                        hintText: 'یہاں اپنا نوٹ لکھیں...',
                        hintStyle: TextStyle(color: bodyText.withOpacity(0.5)),
                      ),
                    ),
                    if (_isListening)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Chip(
                          backgroundColor: theme['button']?.withOpacity(0.9),
                          label: Text(_lastWords.isEmpty ? 'Listening...' : _lastWords, 
                              style: TextStyle(color: theme['text_on_button'], fontWeight: FontWeight.bold)),
                          avatar: Icon(Icons.mic, color: theme['text_on_button'], size: 20),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}