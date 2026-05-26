import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

/// Azure TTS 服务
class AzureTtsService {
  final String apiKey;
  final String region;

  AzureTtsService({
    required this.apiKey,
    required this.region,
  });

  /// 将文本转换为语音并返回音频数据
  Future<Uint8List> textToSpeech({
    required String text,
    String voice = 'zh-CN-XiaoxiaoNeural',
    double rate = 1.0,
    double pitch = 1.0,
  }) async {
    if (apiKey.isEmpty) {
      throw Exception('API Key is empty');
    }

    // 构建请求 URL
    final url = Uri.parse('https://$region.tts.speech.microsoft.com/cognitiveservices/v1');

    // 构建 SSML
    final ssml = _buildSsml(text, voice, rate, pitch);

    // 发送请求
    final response = await http.post(
      url,
      headers: {
        'Ocp-Apim-Subscription-Key': apiKey,
        'Content-Type': 'application/ssml+xml',
        'X-Microsoft-OutputFormat': 'audio-24khz-48kbitrate-mono-mp3',
        'User-Agent': 'LearnFlutter',
      },
      body: utf8.encode(ssml),
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    } else if (response.statusCode == 401) {
      throw Exception('API Key 无效或未授权');
    } else if (response.statusCode == 429) {
      throw Exception('请求过于频繁，请稍后再试');
    } else {
      throw Exception('请求失败: ${response.statusCode} - ${response.body}');
    }
  }

  /// 构建 SSML (Speech Synthesis Markup Language)
  String _buildSsml(String text, String voice, double rate, double pitch) {
    // 转换速率为百分比格式 (1.0 = 0%, 1.5 = +50%, 0.5 = -50%)
    final ratePercent = ((rate - 1.0) * 100).toInt();
    final rateStr = ratePercent >= 0 ? '+$ratePercent%' : '$ratePercent%';

    // 转换音调为百分比格式
    final pitchPercent = ((pitch - 1.0) * 100).toInt();
    final pitchStr = pitchPercent >= 0 ? '+$pitchPercent%' : '$pitchPercent%';

    return '''<speak version='1.0' xml:lang='zh-CN'>
<voice xml:lang='zh-CN' name='$voice'>
<prosody rate='$rateStr' pitch='$pitchStr'>
$text
</prosody>
</voice>
</speak>''';
  }

  /// 获取可用的语音列表
  Future<List<TtsVoice>> getVoices() async {
    if (apiKey.isEmpty) {
      throw Exception('API Key is empty');
    }

    final url = Uri.parse(
      'https://$region.tts.speech.microsoft.com/cognitiveservices/voices/list',
    );

    final response = await http.get(
      url,
      headers: {
        'Ocp-Apim-Subscription-Key': apiKey,
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => TtsVoice.fromJson(e)).toList();
    } else {
      throw Exception('获取语音列表失败: ${response.statusCode}');
    }
  }

  /// 获取推荐的中文语音
  List<TtsVoice> getRecommendedChineseVoices() {
    return const [
      TtsVoice(
        shortName: 'zh-CN-XiaoxiaoNeural',
        name: '晓晓 (女声)',
        locale: 'zh-CN',
        gender: 'Female',
        description: '自然、温和的女声',
      ),
      TtsVoice(
        shortName: 'zh-CN-YunxiNeural',
        name: '云希 (男声)',
        locale: 'zh-CN',
        gender: 'Male',
        description: '自然、温和的男声',
      ),
      TtsVoice(
        shortName: 'zh-CN-YunyangNeural',
        name: '云扬 (男声)',
        locale: 'zh-CN',
        gender: 'Male',
        description: '亲切、自然的男声',
      ),
      TtsVoice(
        shortName: 'zh-CN-XiaoyiNeural',
        name: '晓伊 (女声)',
        locale: 'zh-CN',
        gender: 'Female',
        description: '温暖、亲切的女声',
      ),
      TtsVoice(
        shortName: 'zh-CN-YunjeiNeural',
        name: '云健 (男声)',
        locale: 'zh-CN',
        gender: 'Male',
        description: '活泼、有趣的男声',
      ),
    ];
  }
}

/// TTS 语音模型
class TtsVoice {
  final String shortName;
  final String name;
  final String locale;
  final String gender;
  final String description;

  const TtsVoice({
    required this.shortName,
    required this.name,
    required this.locale,
    required this.gender,
    this.description = '',
  });

  factory TtsVoice.fromJson(Map<String, dynamic> json) {
    return TtsVoice(
      shortName: json['ShortName'] ?? '',
      name: json['LocalName'] ?? json['Name'] ?? '',
      locale: json['Locale'] ?? '',
      gender: json['Gender'] ?? '',
      description: json['Description'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ShortName': shortName,
      'Name': name,
      'Locale': locale,
      'Gender': gender,
      'Description': description,
    };
  }
}
