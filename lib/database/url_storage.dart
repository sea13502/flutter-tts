import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

/// 简单的文件存储服务 - 纯 Dart 实现，无需原生插件
class UrlStorage {
  static final UrlStorage instance = UrlStorage._internal();
  static const String _fileName = 'saved_urls.json';
  List<String> _urls = [];
  bool _isLoaded = false;

  UrlStorage._internal();

  List<String> get urls => _urls;

  Future<String> _getFilePath() async {
    // 获取应用文档目录
    final directory = _getDocumentsDirectory();
    return '${directory.path}/$_fileName';
  }

  Directory _getDocumentsDirectory() {
    if (kIsWeb) {
      // Web 平台使用临时存储
      throw UnsupportedError('Web platform not supported for file storage');
    }

    // 根据平台返回不同的目录
    if (Platform.isAndroid || Platform.isIOS) {
      // 移动平台：使用应用的临时目录（兼容性最好）
      return Directory.systemTemp;
    } else if (Platform.isWindows) {
      // Windows: 用户文档目录
      final home = Platform.environment['USERPROFILE'] ?? '.';
      return Directory('$home\\Documents\\FlutterApps');
    } else if (Platform.isMacOS || Platform.isLinux) {
      // macOS/Linux: 用户主目录
      final home = Platform.environment['HOME'] ?? '.';
      return Directory('$home/.flutter_apps');
    }

    // 默认使用临时目录
    return Directory.systemTemp;
  }

  Future<void> _ensureDirectoryExists(String filePath) async {
    final directory = Directory(filePath).parent;
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
  }

  Future<void> load() async {
    if (_isLoaded) return;

    try {
      final filePath = await _getFilePath();
      await _ensureDirectoryExists(filePath);

      final file = File(filePath);
      if (await file.exists()) {
        final contents = await file.readAsString();
        if (contents.isNotEmpty) {
          final List<dynamic> decoded = jsonDecode(contents);
          _urls = decoded.cast<String>();
        } else {
          _urls = [];
        }
      } else {
        _urls = [];
      }

      // 如果是空的，添加一些示例数据
      if (_urls.isEmpty) {
        _urls.addAll([
          'https://www.baidu.com',
          'https://www.bilibili.com',
          'https://github.com',
        ]);
        await save();
      }

      _isLoaded = true;
    } catch (e) {
      print('加载失败: $e');
      _urls = [
        'https://www.baidu.com',
        'https://www.bilibili.com',
        'https://github.com',
      ];
      _isLoaded = true;
    }
  }

  Future<void> save() async {
    try {
      final filePath = await _getFilePath();
      await _ensureDirectoryExists(filePath);

      final file = File(filePath);
      final data = jsonEncode(_urls);
      await file.writeAsString(data);
    } catch (e) {
      print('保存失败: $e');
    }
  }

  Future<bool> addUrl(String url) async {
    await load();

    if (_urls.contains(url)) {
      return false; // 已存在
    }

    _urls.insert(0, url);
    await save();
    return true;
  }

  Future<bool> removeUrl(String url) async {
    await load();

    if (_urls.remove(url)) {
      await save();
      return true;
    }
    return false;
  }

  Future<bool> containsUrl(String url) async {
    await load();
    return _urls.contains(url);
  }

  Future<void> clear() async {
    _urls.clear();
    await save();
  }

  Future<int> get count async {
    await load();
    return _urls.length;
  }
}
