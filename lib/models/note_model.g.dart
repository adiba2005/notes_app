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
      id: fields[0] as String,
      title: fields[1] as String,
      text: fields[2] as String,
      font: fields[3] as String,
      bold: fields[4] as bool,
      italic: fields[5] as bool,
      underline: fields[6] as bool,
      size: fields[7] as double,
      dateTime: fields[9] as String?,
      bgColorValue: fields[8] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, NoteModel obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.text)
      ..writeByte(3)
      ..write(obj.font)
      ..writeByte(4)
      ..write(obj.bold)
      ..writeByte(5)
      ..write(obj.italic)
      ..writeByte(6)
      ..write(obj.underline)
      ..writeByte(7)
      ..write(obj.size)
      ..writeByte(8)
      ..write(obj.bgColorValue)
      ..writeByte(9)
      ..write(obj.dateTime);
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
