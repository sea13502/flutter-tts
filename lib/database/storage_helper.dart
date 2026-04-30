import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class StorageHelper {
  static final StorageHelper instance = StorageHelper._internal();
  static const String _fileName = 'saved_urls.json';
  List<String> _cachedUrls = [];

  StorageHelper._internal();

  List<String> get cachedUrls => _cachedUrls;

  Future<File> _getFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_fileName');
  }

  Future<void> saveUrls(List<String> urls) async {
    try {
      final file = await _getFile();
      final data = jsonEncode(urls);
      await file.writeAsString(data);
      _cachedUrls = urls;
    } catch (e) {
      print('保存失败: $e');
      rethrow;
    }
  }

  Future<List<String>> loadUrls() async {
    try {
      final file = await _getFile();
      if (await file.exists()) {
        final contents = await file.readAsString();
        final urls = List<String>.from(jsonDecode(contents));
        _cachedUrls = urls;
        return urls;
      }
      _cachedUrls = [];
      return [];
    } catch (e) {
      print('加载失败: $e');
      _cachedUrls = [];
      return [];
    }
  }

  Future<void> addUrl(String url) async {
    final urls = await loadUrls();
    if (urls.contains(url)) {
      throw Exception('网址已存在');
    }
    urls.insert(0, url);
    await saveUrls(urls);
  }

  Future<void> removeUrl(String url) async {
    final urls = await loadUrls();
    urls.remove(url);
    await saveUrls(urls);
  }

  Future<bool> urlExists(String url) async {
    final urls = await loadUrls();
    return urls.contains(url);
  }

  Future<void> clearAll() async {
    final file = await _getFile();
    if (await file.exists()) {
      await file.delete();
    }
    _cachedUrls = [];
  }
}
