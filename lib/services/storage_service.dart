import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';

class AppSettings {
  String apiKey;
  AiModel selectedModel;

  AppSettings({
    this.apiKey = '',
    AiModel? selectedModel,
  }) : selectedModel = selectedModel ?? kAiModels.first;
}

class StorageService {
  static const _keySettings = 'settings_v1';
  static const _keyTasks = 'tasks_v1';

  static Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySettings);
    if (raw == null) return AppSettings();
    final m = jsonDecode(raw) as Map<String, dynamic>;
    final modelId = m['modelId'] as String? ?? kAiModels.first.id;
    final model = kAiModels.firstWhere(
      (x) => x.id == modelId,
      orElse: () => kAiModels.first,
    );
    return AppSettings(
      apiKey: (m['apiKey'] as String?) ?? '',
      selectedModel: model,
    );
  }

  static Future<void> saveSettings(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keySettings,
      jsonEncode({'apiKey': s.apiKey, 'modelId': s.selectedModel.id}),
    );
  }

  static Future<List<Task>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyTasks);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> saveTasks(List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTasks, jsonEncode(tasks.map((t) => t.toJson()).toList()));
  }
}
