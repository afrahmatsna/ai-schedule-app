import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart' show TimeOfDay;
import '../models/task.dart';
import 'package:intl/intl.dart';
import 'storage_service.dart';

class AiService {
  static String _tod(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static Future<List<ScheduleBlock>> generateSchedule({
    required List<Task> tasks,
    required TimeOfDay workStart,
    required TimeOfDay workEnd,
    required int breakMinutes,
    required AppSettings settings,
  }) async {
    final now = DateTime.now();

    final taskDescriptions = tasks.map((t) {
      final dl = t.deadline != null
          ? ', deadline: ${DateFormat('MMM d').format(t.deadline!)}'
          : '';
      return '- ${t.name} (${t.durationMinutes} min, priority: ${t.priority.name}$dl)';
    }).join('\n');

    final prompt = '''
You are a schedule optimizer. Generate an optimized daily schedule for these tasks.

Tasks:
$taskDescriptions

Working hours: ${_tod(workStart)} to ${_tod(workEnd)}
Break: $breakMinutes minutes around midday

Rules:
- Schedule high priority tasks first
- Insert one break around midday
- Do not exceed working hours
- Return ONLY a JSON array, no markdown, no explanation

Format:
[{"task":"name","start":"HH:mm","end":"HH:mm","isBreak":false}]
''';

    final model = settings.selectedModel;

    switch (model.provider) {
      case AiProvider.anthropic:
        return _callAnthropic(prompt, settings.apiKey, model.id, now);
      case AiProvider.groq:
        return _callOpenAICompat(
          prompt, settings.apiKey, model.id, now,
          'https://api.groq.com/openai/v1/chat/completions',
        );
      case AiProvider.openai:
        return _callOpenAICompat(
          prompt, settings.apiKey, model.id, now,
          'https://api.openai.com/v1/chat/completions',
        );
      case AiProvider.gemini:
        return _callGemini(prompt, settings.apiKey, model.id, now);
    }
  }

  static Future<List<ScheduleBlock>> _callAnthropic(
      String prompt, String apiKey, String model, DateTime now) async {
    final response = await http.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': model,
        'max_tokens': 1000,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Anthropic error ${response.statusCode}: ${response.body}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>;
    final text = content
        .where((b) => (b as Map<String, dynamic>)['type'] == 'text')
        .map((b) => (b as Map<String, dynamic>)['text'] as String)
        .join('');
    return _parseBlocks(text, now);
  }

  static Future<List<ScheduleBlock>> _callOpenAICompat(
      String prompt, String apiKey, String model, DateTime now, String url) async {
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        'model': model,
        'max_tokens': 1000,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('API error ${response.statusCode}: ${response.body}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final text =
        (data['choices'] as List<dynamic>)[0]['message']['content'] as String;
    return _parseBlocks(text, now);
  }

  static Future<List<ScheduleBlock>> _callGemini(
      String prompt, String apiKey, String model, DateTime now) async {
    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {
          'maxOutputTokens': 1000,
          'temperature': 0.2,
        },
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Gemini error ${response.statusCode}: ${response.body}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final text = (data['candidates'] as List<dynamic>)[0]['content']['parts']
        [0]['text'] as String;
    return _parseBlocks(text, now);
  }

  static List<ScheduleBlock> _parseBlocks(String text, DateTime now) {
    final cleaned = text.replaceAll(RegExp(r'```json|```'), '').trim();
    final start = cleaned.indexOf('[');
    final end = cleaned.lastIndexOf(']');
    if (start == -1 || end == -1) {
      throw Exception('Could not parse AI response. Try again.');
    }
    final blocks = jsonDecode(cleaned.substring(start, end + 1)) as List<dynamic>;
    return blocks.map((b) {
      final m = b as Map<String, dynamic>;
      return ScheduleBlock(
        taskName: m['task'] as String,
        startTime: _parseTime(m['start'] as String, now),
        endTime: _parseTime(m['end'] as String, now),
        isBreak: (m['isBreak'] as bool?) ?? false,
      );
    }).toList();
  }

  static DateTime _parseTime(String hhmm, DateTime base) {
    final parts = hhmm.split(':');
    return DateTime(base.year, base.month, base.day,
        int.parse(parts[0]), int.parse(parts[1]));
  }
}
