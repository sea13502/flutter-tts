# 微软 Azure TTS 文字转语音功能

## 功能概述

本项目集成了微软 Azure 文字转语音（TTS）服务，提供以下功能：

1. **API 配置管理**：保存和管理 Azure Speech API Key 和 Region
2. **文字转语音**：将文字转换为语音并保存为 MP3 文件
3. **语音列表**：查看历史转换记录
4. **音频播放**：直接在应用内播放生成的语音
5. **分享功能**：将语音文件分享到其他应用

## 文件结构

```
lib/
├── services/
│   ├── azure_config_service.dart      # Azure 配置存储服务
│   ├── azure_tts_service.dart         # Azure TTS 核心服务
│   ├── tts_database_service.dart      # 数据库服务
│   └── audio_file_service.dart        # 音频文件管理服务
├── models/
│   └── tts_record.dart                # TTS 记录数据模型
└── pages/
    └── tts_page.dart                  # TTS 功能页面
```

## 使用方法

### 1. 获取 Azure Speech API Key

1. 访问 [Azure Portal](https://portal.azure.com/)
2. 创建 Speech Services 资源
3. 获取 API Key 和 Region

常见 Region：
- `eastasia` - 东亚（香港）
- `southeastasia` - 东南亚（新加坡）
- `chinanorth` - 中国北部（北京）
- `chinaeast` - 中国东部（上海）

### 2. 配置 API

1. 打开应用，点击「文字转语音」
2. 在「转换」标签页中输入：
   - **API Key**：你的 Azure Speech API Key
   - **Region**：你的服务区域（如 `eastasia`）
3. 点击「保存配置」

### 3. 转换文字为语音

1. 在输入框中输入要转换的文字
2. 选择语音（推荐中文语音）：
   - 晓晓（女声）- 自然、温和
   - 云希（男声）- 自然、温和
   - 云扬（男声）- 亲切、自然
   - 晓伊（女声）- 温暖、亲切
   - 云健（男声）- 活泼、有趣
3. 调整速率和音调（0.5x - 2.0x）
4. 点击「开始转换」

### 4. 播放和管理记录

1. 切换到「记录」标签页
2. 查看所有历史转换记录
3. 点击「播放」按钮收听语音
4. 点击「分享」按钮分享到其他应用
5. 点击「删除」按钮删除记录和音频文件

## 技术实现

### Azure TTS API 调用

使用 SSML（Speech Synthesis Markup Language）格式发送请求：

```
POST https://{region}.tts.speech.microsoft.com/cognitiveservices/v1
Headers:
  - Ocp-Apim-Subscription-Key: {apiKey}
  - Content-Type: application/ssml+xml
  - X-Microsoft-OutputFormat: audio-24khz-48kbitrate-mono-mp3
Body:
  <speak version='1.0' xml:lang='zh-CN'>
    <voice xml:lang='zh-CN' name='{voice}'>
      <prosody rate='{rate}' pitch='{pitch}'>
        {text}
      </prosody>
    </voice>
  </speak>
```

### 数据存储

**SharedPreferences**：
- API Key 配置
- Region 配置

**SQLite 数据库**：
- 转换记录（文字、音频路径、语音参数、创建时间等）

**本地文件系统**：
- MP3 音频文件存储在 `ApplicationDocumentsDirectory/tts_audio/`

### 主要依赖

```yaml
dependencies:
  http: ^1.2.0                    # HTTP 请求
  shared_preferences: ^2.2.2      # 配置存储
  path_provider: ^2.1.2           # 文件路径
  audioplayers: ^6.0.0            # 音频播放
  share_plus: ^7.2.1              # 分享功能
  uuid: ^4.3.1                    # 唯一ID生成
  sqflite: ^2.3.0                 # 数据库
```

## 错误处理

- **401 错误**：API Key 无效或未授权
- **429 错误**：请求过于频繁，请稍后再试
- **其他错误**：查看具体错误信息

## 注意事项

1. Azure TTS 免费层有限制，请查看官方文档了解配额
2. 音频文件保存在应用沙盒目录，卸载应用会删除所有数据
3. 分享功能需要目标应用支持接收音频文件
4. 首次转换可能需要较长时间（网络请求）

## 后续优化方向

- [ ] 支持批量转换
- [ ] 添加音频文件导出功能
- [ ] 支持更多语音参数（如音量、静音时长等）
- [ ] 添加语音预览功能
- [ ] 支持更多 TTS 服务提供商
