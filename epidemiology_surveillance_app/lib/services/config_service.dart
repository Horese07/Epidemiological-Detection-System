import 'dart:io';
import 'package:path_provider/path_provider.dart';

class ConfigService {
  static late String _baseUrl;
  static const String _configFileName = 'config.env';
  static const String _defaultBaseUrl = 'http://192.168.137.1:8080';

  /// Initialize configuration from file or use default
  static Future<void> initialize() async {
    try {
      // Try to get config from external storage first (user-editable)
      File? externalConfigFile = await _getTryExternalConfigFile();
      
      if (externalConfigFile != null && await externalConfigFile.exists()) {
        print('📂 Config file found in external storage: ${externalConfigFile.path}');
        final content = await externalConfigFile.readAsString();
        _parseConfig(content);
        return;
      }

      // Fall back to app documents directory
      final configFile = await _getConfigFile();
      
      if (await configFile.exists()) {
        print('📂 Config file found in app docs: ${configFile.path}');
        final content = await configFile.readAsString();
        _parseConfig(content);
      } else {
        print('⚠️ Config file not found, using default URL: $_defaultBaseUrl');
        _baseUrl = _defaultBaseUrl;
        
        // Create template config file for user
        try {
          await configFile.writeAsString('BASE_URL=$_defaultBaseUrl\n');
          print('📝 Created config.env template at: ${configFile.path}');
          
          // Also try to create in external storage
          try {
            final externalDir = await getExternalStorageDirectory();
            if (externalDir != null) {
              final externalConfigPath = '${externalDir.path}/$_configFileName';
              await File(externalConfigPath).writeAsString('BASE_URL=$_defaultBaseUrl\n');
              print('📝 Also created config.env in: $externalConfigPath');
            }
          } catch (e) {
            print('⚠️ Could not write external config: $e');
          }
        } catch (e) {
          print('⚠️ Could not write config file: $e');
        }
      }
    } catch (e) {
      print('❌ Error loading config: $e');
      _baseUrl = _defaultBaseUrl;
    }
  }

  /// Try to get config from external storage (Downloads or app files directory)
  static Future<File?> _getTryExternalConfigFile() async {
    try {
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        return File('${externalDir.path}/$_configFileName');
      }
    } catch (e) {
      print('⚠️ Could not access external storage: $e');
    }
    return null;
  }

  /// Parse BASE_URL from config file content
  static void _parseConfig(String content) {
    final lines = content.split('\n');
    
    for (final line in lines) {
      if (line.trim().startsWith('BASE_URL=')) {
        final parts = line.split('=');
        final url = parts.length > 1 ? parts[1].trim() : '';
        
        // Ensure URL has http/https scheme
        if (url.isNotEmpty) {
          if (!url.startsWith('http://') && !url.startsWith('https://')) {
            _baseUrl = 'http://$url';
          } else {
            _baseUrl = url;
          }
          print('✅ Loaded BASE_URL from config: $_baseUrl');
          return;
        }
      }
    }
    
    print('⚠️ BASE_URL not found in config, using default: $_defaultBaseUrl');
    _baseUrl = _defaultBaseUrl;
  }

  /// Get the configuration file path (app documents directory)
  static Future<File> _getConfigFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_configFileName');
  }

  /// Get the current BASE_URL
  static String getBaseUrl() => _baseUrl;

  /// Get the config file path (useful for instructions)
  static Future<String> getConfigPath() async {
    final file = await _getConfigFile();
    return file.path;
  }

  /// Update BASE_URL in config file (for runtime changes if needed)
  static Future<void> setBaseUrl(String newUrl) async {
    try {
      final configFile = await _getConfigFile();
      
      // Ensure URL has http/https scheme
      final url = newUrl.startsWith('http') ? newUrl : 'http://$newUrl';
      
      await configFile.writeAsString('BASE_URL=$url\n');
      _baseUrl = url;
      
      print('✅ Updated BASE_URL to: $_baseUrl');
    } catch (e) {
      print('❌ Error updating config: $e');
    }
  }
}
