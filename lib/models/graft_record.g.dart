// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'graft_record.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class GraftRecordAdapter extends TypeAdapter<GraftRecord> {
  @override
  final int typeId = 3;

  @override
  GraftRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return GraftRecord(
      client: fields[0] as String,
      variety: fields[1] as String,
      employee: fields[2] as String,
      count: fields[3] as int,
      date: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, GraftRecord obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.client)
      ..writeByte(1)
      ..write(obj.variety)
      ..writeByte(2)
      ..write(obj.employee)
      ..writeByte(3)
      ..write(obj.count)
      ..writeByte(4)
      ..write(obj.date);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GraftRecordAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
