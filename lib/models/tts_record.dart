/// TTS 记录模型
class TtsRecord {
  final String id;
  final String text;
  final String audioPath;
  final String voice;
  final double rate;
  final double pitch;
  final DateTime createdAt;
  final int duration; // 秒

  TtsRecord({
    required this.id,
    required this.text,
    required this.audioPath,
    required this.voice,
    required this.rate,
    required this.pitch,
    required this.createdAt,
    required this.duration,
  });

  // 将记录转换为 Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'audioPath': audioPath,
      'voice': voice,
      'rate': rate,
      'pitch': pitch,
      'createdAt': createdAt.toIso8601String(),
      'duration': duration,
    };
  }

  // 从 Map 创建记录
  factory TtsRecord.fromMap(Map<String, dynamic> map) {
    return TtsRecord(
      id: map['id'] as String,
      text: map['text'] as String,
      audioPath: map['audioPath'] as String,
      voice: map['voice'] as String,
      rate: (map['rate'] as num).toDouble(),
      pitch: (map['pitch'] as num).toDouble(),
      createdAt: DateTime.parse(map['createdAt'] as String),
      duration: map['duration'] as int,
    );
  }

  // 复制并修改部分字段
  TtsRecord copyWith({
    String? id,
    String? text,
    String? audioPath,
    String? voice,
    double? rate,
    double? pitch,
    DateTime? createdAt,
    int? duration,
  }) {
    return TtsRecord(
      id: id ?? this.id,
      text: text ?? this.text,
      audioPath: audioPath ?? this.audioPath,
      voice: voice ?? this.voice,
      rate: rate ?? this.rate,
      pitch: pitch ?? this.pitch,
      createdAt: createdAt ?? this.createdAt,
      duration: duration ?? this.duration,
    );
  }
}
