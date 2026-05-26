import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/tts_record.dart';

/// TTS 记录数据库服务
class TtsDatabaseService {
  static final TtsDatabaseService _instance = TtsDatabaseService._internal();
  factory TtsDatabaseService() => _instance;
  TtsDatabaseService._internal();

  Database? _database;
  static const String _tableName = 'tts_records';
  static const int _dbVersion = 1;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final String dbPath = join(appDocDir.path, 'tts_records.db');

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            TEXT PRIMARY KEY,
            text TEXT NOT NULL,
            audioPath TEXT NOT NULL,
            voice TEXT NOT NULL,
            rate REAL NOT NULL,
            pitch REAL NOT NULL,
            createdAt TEXT NOT NULL,
            duration INTEGER NOT NULL
          )
        ''');

        // 创建索引
        await db.execute('''
          CREATE INDEX idx_created_at ON $_tableName(createdAt DESC)
        ''');
      },
    );
  }

  /// 插入记录
  Future<void> insertRecord(TtsRecord record) async {
    final db = await database;
    await db.insert(
      _tableName,
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 获取所有记录（按创建时间倒序）
  Future<List<TtsRecord>> getAllRecords() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      orderBy: 'createdAt DESC',
    );
    return maps.map((map) => TtsRecord.fromMap(map)).toList();
  }

  /// 根据 ID 获取记录
  Future<TtsRecord?> getRecordById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return TtsRecord.fromMap(maps.first);
  }

  /// 删除记录
  Future<void> deleteRecord(String id) async {
    final db = await database;
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 删除记录并删除音频文件
  Future<void> deleteRecordWithFile(String id) async {
    final record = await getRecordById(id);
    if (record != null) {
      // 删除音频文件
      final file = File(record.audioPath);
      if (await file.exists()) {
        await file.delete();
      }
      // 删除数据库记录
      await deleteRecord(id);
    }
  }

  /// 清空所有记录
  Future<void> clearAllRecords() async {
    final db = await database;
    await db.delete(_tableName);
  }

  /// 清空所有记录和文件
  Future<void> clearAllWithFiles() async {
    final records = await getAllRecords();
    // 删除所有音频文件
    for (final record in records) {
      final file = File(record.audioPath);
      if (await file.exists()) {
        await file.delete();
      }
    }
    // 清空数据库
    await clearAllRecords();
  }

  /// 更新记录
  Future<void> updateRecord(TtsRecord record) async {
    final db = await database;
    await db.update(
      _tableName,
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  /// 获取记录数量
  Future<int> getRecordCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM $_tableName');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// 关闭数据库
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
