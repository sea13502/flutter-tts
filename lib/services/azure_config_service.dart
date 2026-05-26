import 'package:shared_preferences/shared_preferences.dart';

/// Azure TTS 配置服务
class AzureConfigService {
  static const String _apiKeyKey = 'azure_tts_api_key';
  static const String _regionKey = 'azure_tts_region';
  static const String _defaultRegion = 'eastasia';

  static final AzureConfigService _instance = AzureConfigService._internal();
  factory AzureConfigService() => _instance;
  AzureConfigService._internal();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// 获取 API Key
  Future<String> getApiKey() async {
    await init();
    return _prefs?.getString(_apiKeyKey) ?? '';
  }

  /// 保存 API Key
  Future<void> setApiKey(String key) async {
    await init();
    await _prefs?.setString(_apiKeyKey, key);
  }

  /// 获取 Region
  Future<String> getRegion() async {
    await init();
    return _prefs?.getString(_regionKey) ?? _defaultRegion;
  }

  /// 保存 Region
  Future<void> setRegion(String region) async {
    await init();
    await _prefs?.setString(_regionKey, region);
  }

  /// 检查是否已配置
  Future<bool> isConfigured() async {
    final key = await getApiKey();
    return key.isNotEmpty;
  }

  /// 清除配置
  Future<void> clearConfig() async {
    await init();
    await _prefs?.remove(_apiKeyKey);
    await _prefs?.remove(_regionKey);
  }
}
