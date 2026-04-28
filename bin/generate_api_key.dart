import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

void main(List<String> args) {
  String name = 'Default System';
  List<String> permissions = ['verify', 'register'];
  
  // Parse arguments
  for (int i = 0; i < args.length; i++) {
    if (args[i] == '--name' && i + 1 < args.length) {
      name = args[i + 1];
    } else if (args[i] == '--permissions' && i + 1 < args.length) {
      permissions = args[i + 1].split(',');
    }
  }
  
  // Generate API key
  final uuid = const Uuid().v4();
  final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
  final combined = '$uuid-$timestamp';
  final bytes = utf8.encode(combined);
  final hash = sha256.convert(bytes);
  final apiKey = 'frapi_${hash.toString().substring(0, 48)}';
  
  // Create key object
  final keyData = {
    'key': apiKey,
    'name': name,
    'permissions': permissions,
    'createdAt': DateTime.now().toIso8601String(),
    'active': true,
  };
  
  // Load existing keys
  final configFile = File('config/api_keys.json');
  Map<String, dynamic> config = {'keys': []};
  
  if (configFile.existsSync()) {
    final content = configFile.readAsStringSync();
    config = json.decode(content) as Map<String, dynamic>;
  } else {
    configFile.createSync(recursive: true);
  }
  
  // Add new key
  (config['keys'] as List).add(keyData);
  
  // Save
  configFile.writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(config),
  );
  
  print('✅ API Key Generated Successfully!');
  print('');
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  print('API Key: $apiKey');
  print('Name: $name');
  print('Permissions: ${permissions.join(', ')}');
  print('Created: ${keyData['createdAt']}');
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  print('');
  print('⚠️  Keep this key secure! It cannot be retrieved later.');
  print('');
  print('Usage Example:');
  print('curl -H "X-API-Key: $apiKey" http://localhost:8080/api/v1/verify');
}
