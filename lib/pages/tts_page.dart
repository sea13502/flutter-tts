import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/azure_config_service.dart';
import '../services/azure_tts_service.dart';
import '../services/tts_database_service.dart';
import '../services/audio_file_service.dart';
import '../models/tts_record.dart';

/// TTS 文字转语音页面
class TtsPage extends StatefulWidget {
  const TtsPage({super.key});

  @override
  State<TtsPage> createState() => _TtsPageState();
}

class _TtsPageState extends State<TtsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _regionController = TextEditingController();

  // TTS 参数
  String _selectedVoice = 'zh-CN-XiaoxiaoNeural';
  double _rate = 1.0;
  double _pitch = 1.0;

  // 状态
  bool _isConverting = false;
  bool _isConfigured = false;
  List<TtsRecord> _records = [];
  AudioPlayer? _audioPlayer;
  String? _currentlyPlayingId;

  // 服务
  final AzureConfigService _configService = AzureConfigService();
  final TtsDatabaseService _dbService = TtsDatabaseService();
  final AudioFileService _fileService = AudioFileService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _audioPlayer = AudioPlayer();
    _loadConfig();
    _loadRecords();

    // 监听播放完成
    _audioPlayer?.onPlayerComplete.listen((_) {
      setState(() {
        _currentlyPlayingId = null;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _textController.dispose();
    _apiKeyController.dispose();
    _regionController.dispose();
    _audioPlayer?.dispose();
    super.dispose();
  }

  /// 加载配置
  Future<void> _loadConfig() async {
    final apiKey = await _configService.getApiKey();
    final region = await _configService.getRegion();
    final configured = await _configService.isConfigured();

    setState(() {
      _apiKeyController.text = apiKey;
      _regionController.text = region;
      _isConfigured = configured;
    });
  }

  /// 保存配置
  Future<void> _saveConfig() async {
    await _configService.setApiKey(_apiKeyController.text.trim());
    await _configService.setRegion(_regionController.text.trim());

    final configured = await _configService.isConfigured();
    setState(() {
      _isConfigured = configured;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(configured ? '配置保存成功' : '请输入有效的 API Key'),
          backgroundColor: configured ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  /// 文字转语音
  Future<void> _convertToSpeech() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      _showSnackBar('请输入要转换的文字', Colors.orange);
      return;
    }

    if (!_isConfigured) {
      _showSnackBar('请先配置 Azure API Key', Colors.red);
      _tabController.animateTo(0);
      return;
    }

    setState(() {
      _isConverting = true;
    });

    try {
      final apiKey = await _configService.getApiKey();
      final region = await _configService.getRegion();

      final ttsService = AzureTtsService(
        apiKey: apiKey,
        region: region,
      );

      final audioData = await ttsService.textToSpeech(
        text: text,
        voice: _selectedVoice,
        rate: _rate,
        pitch: _pitch,
      );

      // 保存音频文件
      final audioPath = await _fileService.saveAudioFile(audioData);

      // 保存记录到数据库
      final record = TtsRecord(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: text,
        audioPath: audioPath,
        voice: _selectedVoice,
        rate: _rate,
        pitch: _pitch,
        createdAt: DateTime.now(),
        duration: 0, // 可以通过解析音频文件获取实际时长
      );

      await _dbService.insertRecord(record);
      await _loadRecords();

      if (mounted) {
        _showSnackBar('转换成功！', Colors.green);
        _tabController.animateTo(1);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('转换失败: $e', Colors.red);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isConverting = false;
        });
      }
    }
  }

  /// 加载记录列表
  Future<void> _loadRecords() async {
    final records = await _dbService.getAllRecords();
    setState(() {
      _records = records;
    });
  }

  /// 播放音频
  Future<void> _playAudio(TtsRecord record) async {
    try {
      final exists = await _fileService.fileExists(record.audioPath);
      if (!exists) {
        _showSnackBar('音频文件不存在', Colors.red);
        return;
      }

      if (_currentlyPlayingId == record.id) {
        // 暂停
        await _audioPlayer?.pause();
        setState(() {
          _currentlyPlayingId = null;
        });
      } else {
        // 播放
        await _audioPlayer?.stop();
        await _audioPlayer?.play(DeviceFileSource(record.audioPath));
        setState(() {
          _currentlyPlayingId = record.id;
        });
      }
    } catch (e) {
      _showSnackBar('播放失败: $e', Colors.red);
    }
  }

  /// 停止播放
  Future<void> _stopPlaying() async {
    await _audioPlayer?.stop();
    setState(() {
      _currentlyPlayingId = null;
    });
  }

  /// 分享音频
  Future<void> _shareAudio(TtsRecord record) async {
    try {
      final exists = await _fileService.fileExists(record.audioPath);
      if (!exists) {
        _showSnackBar('音频文件不存在', Colors.red);
        return;
      }

      await Share.shareXFiles(
        [XFile(record.audioPath)],
        text: '分享语音: ${record.text}',
      );
    } catch (e) {
      _showSnackBar('分享失败: $e', Colors.red);
    }
  }

  /// 删除记录
  Future<void> _deleteRecord(TtsRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定要删除这条记录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _dbService.deleteRecordWithFile(record.id);
      await _loadRecords();
      if (mounted) {
        _showSnackBar('删除成功', Colors.green);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('文字转语音'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '转换', icon: Icon(Icons.record_voice_over)),
            Tab(text: '记录', icon: Icon(Icons.history)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildConvertTab(),
          _buildRecordsTab(),
        ],
      ),
    );
  }

  /// 转换标签页
  Widget _buildConvertTab() {
    final voices = AzureTtsService(
      apiKey: '',
      region: '',
    ).getRecommendedChineseVoices();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // API 配置卡片
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.settings, color: Colors.deepPurple),
                      const SizedBox(width: 8),
                      Text(
                        'Azure API 配置',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Spacer(),
                      Icon(
                        _isConfigured ? Icons.check_circle : Icons.warning,
                        color: _isConfigured ? Colors.green : Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _apiKeyController,
                    decoration: const InputDecoration(
                      labelText: 'API Key',
                      hintText: '输入 Azure Speech API Key',
                      prefixIcon: Icon(Icons.key),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _regionController,
                    decoration: const InputDecoration(
                      labelText: 'Region',
                      hintText: '例如: eastasia, southeastasia',
                      prefixIcon: Icon(Icons.location_on),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _saveConfig,
                    icon: const Icon(Icons.save),
                    label: const Text('保存配置'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 输入文字卡片
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '输入文字',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _textController,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText: '请输入要转换成语音的文字...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 语音选择卡片
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '选择语音',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedVoice,
                    decoration: const InputDecoration(
                      labelText: '语音',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    items: voices.map((voice) {
                      return DropdownMenuItem(
                        value: voice.shortName,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(voice.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            Text(
                              voice.description,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedVoice = value ?? _selectedVoice;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 速率和音调卡片
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '调整参数',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  // 速率
                  Row(
                    children: [
                      const Icon(Icons.speed, size: 20),
                      const SizedBox(width: 8),
                      const Text('速率'),
                      const Spacer(),
                      Text('${_rate.toStringAsFixed(1)}x'),
                    ],
                  ),
                  Slider(
                    value: _rate,
                    min: 0.5,
                    max: 2.0,
                    divisions: 15,
                    label: '${_rate.toStringAsFixed(1)}x',
                    onChanged: (value) {
                      setState(() {
                        _rate = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  // 音调
                  Row(
                    children: [
                      const Icon(Icons.music_note, size: 20),
                      const SizedBox(width: 8),
                      const Text('音调'),
                      const Spacer(),
                      Text('${_pitch.toStringAsFixed(1)}x'),
                    ],
                  ),
                  Slider(
                    value: _pitch,
                    min: 0.5,
                    max: 2.0,
                    divisions: 15,
                    label: '${_pitch.toStringAsFixed(1)}x',
                    onChanged: (value) {
                      setState(() {
                        _pitch = value;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 转换按钮
          ElevatedButton.icon(
            onPressed: _isConverting ? null : _convertToSpeech,
            icon: _isConverting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.play_arrow),
            label: Text(_isConverting ? '转换中...' : '开始转换'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 记录标签页
  Widget _buildRecordsTab() {
    if (_records.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              '暂无记录',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              '转换后的语音会保存在这里',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _records.length,
      itemBuilder: (context, index) {
        final record = _records[index];
        final isPlaying = _currentlyPlayingId == record.id;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 文字内容
                Text(
                  record.text,
                  style: Theme.of(context).textTheme.bodyLarge,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                // 信息行
                Row(
                  children: [
                    Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      record.voice,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.speed, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      '${record.rate}x',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                    const Spacer(),
                    Text(
                      _formatDateTime(record.createdAt),
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // 操作按钮
                Row(
                  children: [
                    // 播放/暂停按钮
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _playAudio(record),
                        icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                        label: Text(isPlaying ? '暂停' : '播放'),
                        style: FilledButton.styleFrom(
                          backgroundColor: isPlaying
                              ? Colors.orange
                              : Colors.deepPurple,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 分享按钮
                    IconButton.outlined(
                      onPressed: () => _shareAudio(record),
                      icon: const Icon(Icons.share),
                      tooltip: '分享',
                    ),
                    // 删除按钮
                    IconButton.outlined(
                      onPressed: () => _deleteRecord(record),
                      icon: const Icon(Icons.delete, color: Colors.red),
                      tooltip: '删除',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 格式化日期时间
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return '刚刚';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}分钟前';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}小时前';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}天前';
    } else {
      return '${dateTime.month}月${dateTime.day}日';
    }
  }
}
