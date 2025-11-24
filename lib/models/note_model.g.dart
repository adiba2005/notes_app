// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'note_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class NoteModelAdapter extends TypeAdapter<NoteModel> {
  @override
  final int typeId = 1;

  @override
  NoteModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return NoteModel(
      title: fields[0] as String,
      text: fields[1] as String,
      font: fields[2] as String,
      bold: fields[3] as bool,
      italic: fields[4] as bool,
      underline: fields[5] as bool,
      size: fields[6] as double,
      bgColorValue: fields[7] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, NoteModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.text)
      ..writeByte(2)
      ..write(obj.font)
      ..writeByte(3)
      ..write(obj.bold)
      ..writeByte(4)
      ..write(obj.italic)
      ..writeByte(5)
      ..write(obj.underline)
      ..writeByte(6)
      ..write(obj.size)
      ..writeByte(7)
      ..write(obj.bgColorValue);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
