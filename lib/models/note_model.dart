import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'note_model.g.dart';

@HiveType(typeId: 1)
class NoteModel extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  String text;

  @HiveField(2)
  String font;

  @HiveField(3)
  bool bold;

  @HiveField(4)
  bool italic;

  @HiveField(5)
  bool underline;

  @HiveField(6)
  double size;

  @HiveField(7)
  int bgColorValue;

  NoteModel({
    required this.title,
    required this.text,
    required this.font,
    required this.bold,
    required this.italic,
    required this.underline,
    required this.size,

    // Allows Hive to pass the raw int value
    int? bgColorValue,

    // Allows the rest of the application to pass a Color object
    Color? bgColor,
  }) : bgColorValue = bgColorValue ?? bgColor?.value ?? Colors.white.value;

  Color get bgColor => Color(bgColorValue);

  NoteModel copyWith({
    String? title,
    String? text,
    String? font,
    bool? bold,
    bool? italic,
    bool? underline,
    double? size,
    Color? bgColor,
  }) {
    return NoteModel(
      title: title ?? this.title,
      text: text ?? this.text,
      font: font ?? this.font,
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
      size: size ?? this.size,
      
      // Pass the new Color, or the existing Color, to the constructor.
      // The constructor handles converting it to bgColorValue.
      bgColor: bgColor ?? this.bgColor, 
    );
  }
}