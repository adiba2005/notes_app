import 'package:flutter/material.dart';
import '../models/note_model.dart';

class NoteCard extends StatelessWidget {
  final NoteModel note;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onStarToggle; // ⭐ Added for favorite logic
  final Map<String, Color> theme;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onDelete,
    required this.onStarToggle, // ⭐ Added to constructor
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 80),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme['card'],
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              note.title.isEmpty ? 'Untitled Note' : note.title,
              style: TextStyle(
                fontFamily: note.font,
                fontSize: 18,
                fontWeight: FontWeight.normal,
                color: theme['primary_text'] ?? theme['text'],
              ),
              softWrap: true,
              overflow: TextOverflow.visible,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // ⭐ Star / Favorite Button
                IconButton(
                  icon: Icon(
                    note.isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: note.isStarred ? Colors.amber : (theme['secondary_text'] ?? Colors.grey),
                  ),
                  onPressed: onStarToggle,
                ),
                // Delete Button
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}