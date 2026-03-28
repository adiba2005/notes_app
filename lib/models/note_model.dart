import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'note_model.g.dart';

@HiveType(typeId: 1)
class NoteModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String text;

  @HiveField(3)
  String font;

  @HiveField(4)
  bool bold;

  @HiveField(5)
  bool italic;

  @HiveField(6)
  bool underline;

  @HiveField(7)
  double size;

  @HiveField(8)
  int bgColorValue;

  @HiveField(9)
  String dateTime;

  // ⭐ NEW FIELD
  @HiveField(10)
  bool isStarred;

  NoteModel({
    required this.id,
    required this.title,
    required this.text,
    required this.font,
    required this.bold,
    required this.italic,
    required this.underline,
    required this.size,
    this.isStarred = false, // Default to not starred
    String? dateTime,
    int? bgColorValue,
    Color? bgColor,
  })  : bgColorValue = bgColorValue ?? bgColor?.value ?? Colors.white.value,
        dateTime = dateTime ?? DateTime.now().toIso8601String();

  Color get bgColor => Color(bgColorValue);

  // ---------- FIREBASE SERIALIZATION ----------
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'text': text,
      'font': font,
      'bold': bold,
      'italic': italic,
      'underline': underline,
      'size': size,
      'bgColorValue': bgColorValue,
      'dateTime': dateTime,
      'isStarred': isStarred, // Added to map
    };
  }

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title'] ?? '',
      text: map['text'] ?? '',
      font: map['font'] ?? '',
      bold: map['bold'] ?? false,
      italic: map['italic'] ?? false,
      underline: map['underline'] ?? false,
      size: (map['size'] as num?)?.toDouble() ?? 18.0,
      bgColorValue: map['bgColorValue'] ?? Colors.white.value,
      dateTime: map['dateTime'],
      isStarred: map['isStarred'] ?? false, // Added from map
    );
  }

  // ---------- CLONING ----------
  NoteModel copyWith({
    String? title,
    String? text,
    String? font,
    bool? bold,
    bool? italic,
    bool? underline,
    double? size,
    Color? bgColor,
    String? dateTime,
    bool? isStarred, // Added to copyWith
  }) {
    return NoteModel(
      id: id,
      title: title ?? this.title,
      text: text ?? this.text,
      font: font ?? this.font,
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
      size: size ?? this.size,
      bgColor: bgColor ?? this.bgColor,
      dateTime: dateTime ?? this.dateTime,
      isStarred: isStarred ?? this.isStarred, // Added
    );
  }

  static String generateId() => DateTime.now().millisecondsSinceEpoch.toString();
}