import 'dart:io';
import 'dart:convert';

class ApiKeyService {
  static final ApiKeyService _instance = ApiKeyService._internal();
  factory ApiKeyService() => _instance;
  ApiKeyService._internal();

  final Map<String, ApiKey> _keys = {};

  Future<void> loadKeys() async {
    final configPath = Platform.environment['API_KEYS_PATH'] ?? 'config/api_keys.json';
    final file = File(configPath);

    if (!file.existsSync()) {
      print('⚠️  No API keys file found at $configPath');
      print('   Run: dart run bin/generate_api_key.dart');
      return;
    }

    final content = await file.readAsString();
    final config = json.decode(content) as Map<String, dynamic>;
    final keys = config['keys'] as List<dynamic>;

    for (final keyData in keys) {
      final apiKey = ApiKey.fromJson(keyData as Map<String, dynamic>);
      if (apiKey.active) {
        _keys[apiKey.key] = apiKey;
      }
    }

    print('✅ Loaded ${_keys.length} active API key(s)');
  }

  bool isValidKey(String key) => _keys.containsKey(key);

  ApiKey? getKey(String key) => _keys[key];

  bool hasPermission(String key, String permission) {
    final apiKey = _keys[key];
    return apiKey != null && apiKey.permissions.contains(permission);
  }
}

class ApiKey {
  final String key;
  final String name;
  final List<String> permissions;
  final DateTime createdAt;
  final bool active;

  ApiKey({
    required this.key,
    required this.name,
    required this.permissions,
    required this.createdAt,
    required this.active,
  });

  factory ApiKey.fromJson(Map<String, dynamic> json) {
    return ApiKey(
      key: json['key'] as String,
      name: json['name'] as String,
      permissions: (json['permissions'] as List<dynamic>).map((e) => e as String).toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      active: json['active'] as bool? ?? true,
    );
  }
}
