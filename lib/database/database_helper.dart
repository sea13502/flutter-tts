import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;
  static bool _initialized = false;

  DatabaseHelper._internal();

  // 数据库名称和版本
  static const String _databaseName = 'url_bookmark.db';
  static const int _databaseVersion = 1;

  // 表名
  static const String tableUrls = 'urls';

  // 初始化 FFI（必须在第一次使用前调用）
  static void initialize() {
    if (!_initialized) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _initialized = true;
    }
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // 确保已初始化
    initialize();

    // 使用 inMemoryDatabasePath 或getApplicationDocumentsDirectory
    // Windows 桌面使用 inMemoryDatabasePath 或 getDatabasesPath
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    // 打开数据库，如果不存在则创建
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 创建表
    await db.execute('''
      CREATE TABLE $tableUrls (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        url TEXT NOT NULL UNIQUE,
        created_at INTEGER NOT NULL
      )
    ''');

    // 创建索引提高查询性能
    await db.execute('''
      CREATE INDEX idx_url ON $tableUrls(url)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 未来版本升级时使用
    if (oldVersion < 2) {
      // 升级逻辑
    }
  }

  // 插入网址
  Future<int> insertUrl(String url) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    try {
      return await db.insert(
        tableUrls,
        {
          'url': url,
          'created_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } catch (e) {
      throw Exception('网址已存在');
    }
  }

  // 获取所有网址（按时间倒序）
  Future<List<String>> getAllUrls() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableUrls,
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => map['url'] as String).toList();
  }

  // 检查网址是否存在
  Future<bool> urlExists(String url) async {
    final db = await database;
    final result = await db.query(
      tableUrls,
      where: 'url = ?',
      whereArgs: [url],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  // 删除网址
  Future<int> deleteUrl(String url) async {
    final db = await database;
    return await db.delete(
      tableUrls,
      where: 'url = ?',
      whereArgs: [url],
    );
  }

  // 删除所有网址
  Future<int> deleteAllUrls() async {
    final db = await database;
    return await db.delete(tableUrls);
  }

  // 获取网址数量
  Future<int> getUrlCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM $tableUrls');
    return result.first['count'] as int? ?? 0;
  }

  // 关闭数据库
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
