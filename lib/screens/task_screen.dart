import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../services/storage_service.dart';

class TaskScreen extends StatelessWidget {
  final List<Task> tasks;
  final void Function(List<Task>) onTasksChanged;
  final AppSettings settings;

  const TaskScreen({
    super.key,
    required this.tasks,
    required this.onTasksChanged,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final done = tasks.where((t) => t.isDone).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Tasks')),
      body: tasks.isEmpty
          ? const Center(
              child: Text('No tasks yet. Tap + to add one.',
                  style: TextStyle(color: Color(0xFF8E8E93))),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C2C2E),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      _StatCell(label: 'All', value: '${tasks.length}', color: Colors.white),
                      _Div(),
                      _StatCell(label: 'Done', value: '$done', color: const Color(0xFF30D158)),
                      _Div(),
                      _StatCell(label: 'Pending', value: '${tasks.length - done}', color: const Color(0xFF8B7CF6)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                ...tasks.asMap().entries.map((e) {
                  final t = e.value;
                  final color = t.priority == Priority.high
                      ? Colors.red
                      : t.priority == Priority.medium
                          ? Colors.amber
                          : Colors.teal;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C2E),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 3, height: 56,
                          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.name,
                                style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white,
                                  decoration: t.isDone ? TextDecoration.lineThrough : null,
                                )),
                              if (t.description.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(t.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
                              ],
                              const SizedBox(height: 6),
                              Row(children: [
                                if (t.deadline != null) ...[
                                  const Icon(Icons.access_time, size: 12, color: Color(0xFF8E8E93)),
                                  const SizedBox(width: 4),
                                  Text(DateFormat('HH:mm  dd.MM.yy').format(t.deadline!),
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                                  const SizedBox(width: 10),
                                ],
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: color.withAlpha(30), borderRadius: BorderRadius.circular(10)),
                                  child: Text(t.priority.name,
                                    style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
                                ),
                              ]),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            GestureDetector(
                              onTap: () {
                                final updated = tasks.map((x) {
                                  if (x.id == t.id) {
                                    return Task(id: x.id, name: x.name, description: x.description,
                                      durationMinutes: x.durationMinutes, priority: x.priority,
                                      deadline: x.deadline, isDone: !x.isDone);
                                  }
                                  return x;
                                }).toList();
                                onTasksChanged(updated);
                              },
                              child: Container(
                                width: 22, height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: t.isDone ? Colors.transparent : const Color(0xFF8E8E93), width: 1.5),
                                  color: t.isDone ? const Color(0xFF30D158) : Colors.transparent,
                                ),
                                child: t.isDone ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () {
                                final updated = tasks.where((x) => x.id != t.id).toList();
                                onTasksChanged(updated);
                              },
                              child: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF8E8E93)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 100),
              ],
            ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCell({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(children: [
      Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: color)),
    ]),
  );
}

class _Div extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 0.5, height: 40, color: const Color(0xFF3C3C3E));
}
