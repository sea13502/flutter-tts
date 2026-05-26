import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

/// 音频文件管理服务
class AudioFileService {
  static final AudioFileService _instance = AudioFileService._internal();
  factory AudioFileService() => _instance;
  AudioFileService._internal();

  static const String _audioDirName = 'tts_audio';

  /// 获取音频文件保存目录
  Future<Directory> _getAudioDirectory() async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory(path.join(appDocDir.path, _audioDirName));

    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }

    return audioDir;
  }

  /// 保存音频文件
  Future<String> saveAudioFile(Uint8List audioData, {String? fileName}) async {
    final audioDir = await _getAudioDirectory();
    final String finalFileName = fileName ?? '${const Uuid().v4()}.mp3';
    final File file = File(path.join(audioDir.path, finalFileName));

    await file.writeAsBytes(audioData);
    return file.path;
  }

  /// 删除音频文件
  Future<void> deleteAudioFile(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// 获取音频文件大小（格式化）
  Future<String> getFileSize(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      final bytes = await file.length();
      return _formatBytes(bytes);
    }
    return '0 B';
  }

  /// 格式化字节大小
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// 清理所有音频文件
  Future<void> clearAllAudioFiles() async {
    final audioDir = await _getAudioDirectory();
    if (await audioDir.exists()) {
      await audioDir.delete(recursive: true);
      await audioDir.create(recursive: true);
    }
  }

  /// 检查文件是否存在
  Future<bool> fileExists(String filePath) async {
    final file = File(filePath);
    return await file.exists();
  }

  /// 获取所有音频文件
  Future<List<File>> getAllAudioFiles() async {
    final audioDir = await _getAudioDirectory();
    if (!await audioDir.exists()) return [];

    final entities = await audioDir.list().toList();
    return entities.whereType<File>().toList();
  }
}
