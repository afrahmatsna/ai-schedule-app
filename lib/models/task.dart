import 'package:uuid/uuid.dart';

enum Priority { high, medium, low }

enum AiProvider {
  anthropic,
  groq,
  openai,
  gemini,
}

extension AiProviderExt on AiProvider {
  String get label {
    switch (this) {
      case AiProvider.anthropic:
        return 'Anthropic (Claude)';
      case AiProvider.groq:
        return 'Groq (Free)';
      case AiProvider.openai:
        return 'OpenAI';
      case AiProvider.gemini:
        return 'Google Gemini (Free)';
    }
  }
}

class AiModel {
  final String id;
  final String label;
  final AiProvider provider;

  const AiModel({required this.id, required this.label, required this.provider});
}

const List<AiModel> kAiModels = [
  // Anthropic
  AiModel(id: 'claude-sonnet-4-20250514', label: 'Claude Sonnet 4', provider: AiProvider.anthropic),
  AiModel(id: 'claude-haiku-4-5-20251001', label: 'Claude Haiku 4.5', provider: AiProvider.anthropic),
  // Groq - free
  AiModel(id: 'llama-3.3-70b-versatile', label: 'Llama 3.3 70B', provider: AiProvider.groq),
  AiModel(id: 'llama-4-scout-17b-16e-instruct', label: 'Llama 4 Scout', provider: AiProvider.groq),
  AiModel(id: 'moonshotai/kimi-k2-instruct', label: 'Kimi K2', provider: AiProvider.groq),
  // Google Gemini - free tier
  AiModel(id: 'gemini-2.0-flash', label: 'Gemini 2.0 Flash', provider: AiProvider.gemini),
  AiModel(id: 'gemini-1.5-flash', label: 'Gemini 1.5 Flash', provider: AiProvider.gemini),
  AiModel(id: 'gemini-1.5-pro', label: 'Gemini 1.5 Pro', provider: AiProvider.gemini),
  // OpenAI - paid
  AiModel(id: 'gpt-4o-mini', label: 'GPT-4o Mini', provider: AiProvider.openai),
  AiModel(id: 'gpt-4o', label: 'GPT-4o', provider: AiProvider.openai),
];

class Task {
  final String id;
  String name;
  String description;
  int durationMinutes;
  Priority priority;
  DateTime? deadline;
  bool isDone;

  Task({
    String? id,
    required this.name,
    this.description = '',
    required this.durationMinutes,
    required this.priority,
    this.deadline,
    this.isDone = false,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'durationMinutes': durationMinutes,
        'priority': priority.name,
        'deadline': deadline?.toIso8601String(),
        'isDone': isDone,
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        durationMinutes: json['durationMinutes'] as int,
        priority: Priority.values.byName(json['priority'] as String),
        deadline: json['deadline'] != null
            ? DateTime.parse(json['deadline'] as String)
            : null,
        isDone: (json['isDone'] as bool?) ?? false,
      );
}

class ScheduleBlock {
  final String taskName;
  final DateTime startTime;
  final DateTime endTime;
  final bool isBreak;

  const ScheduleBlock({
    required this.taskName,
    required this.startTime,
    required this.endTime,
    this.isBreak = false,
  });
}
