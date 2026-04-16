import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../services/storage_service.dart';

class CalendarScreen extends StatefulWidget {
  final List<Task> tasks;
  final void Function(List<Task>) onTasksChanged;
  final AppSettings settings;

  const CalendarScreen({
    super.key,
    required this.tasks,
    required this.onTasksChanged,
    required this.settings,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedMonth = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  List<Task> get _tasksForDay {
    return widget.tasks.where((t) {
      if (t.deadline == null) return false;
      final d = t.deadline!;
      return d.year == _selectedDay.year &&
          d.month == _selectedDay.month &&
          d.day == _selectedDay.day;
    }).toList();
  }

  bool _hasTask(DateTime day) {
    return widget.tasks.any((t) {
      if (t.deadline == null) return false;
      final d = t.deadline!;
      return d.year == day.year && d.month == day.month && d.day == day.day;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isToday(DateTime d) => _isSameDay(d, DateTime.now());

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final firstWeekday = DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday;
    final allTasks = widget.tasks;
    final doneTasks = allTasks.where((t) => t.isDone).length;
    final inProcess = allTasks.length - doneTasks;

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () => setState(() {
                  _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
                }),
              ),
              Text(
                DateFormat('MMMM').format(_focusedMonth),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Colors.white),
                onPressed: () => setState(() {
                  _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'].map((d) => Expanded(
              child: Center(
                child: Text(d, style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
              ),
            )).toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1,
            ),
            itemCount: daysInMonth + (firstWeekday - 1),
            itemBuilder: (_, i) {
              if (i < firstWeekday - 1) return const SizedBox();
              final day = DateTime(_focusedMonth.year, _focusedMonth.month, i - firstWeekday + 2);
              final isSelected = _isSameDay(day, _selectedDay);
              final isToday = _isToday(day);
              final hasTask = _hasTask(day);
              return GestureDetector(
                onTap: () => setState(() => _selectedDay = day),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isToday || isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    ),
                    if (hasTask && !isSelected)
                      Container(
                        width: 4, height: 4,
                        decoration: const BoxDecoration(
                          color: Color(0xFF8B7CF6), shape: BoxShape.circle),
                      )
                    else
                      const SizedBox(height: 4),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const Text('Result for these days', style: TextStyle(fontSize: 14, color: Color(0xFF8E8E93))),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF2C2C2E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _StatCell(label: 'All task', value: '${allTasks.length}', sub: '100%', valueColor: Colors.white),
                _Divider(),
                _StatCell(label: 'Done', value: '$doneTasks', sub: '${allTasks.isEmpty ? 0 : (doneTasks * 100 / allTasks.length).round()}%', valueColor: const Color(0xFF30D158)),
                _Divider(),
                _StatCell(label: 'In process', value: '$inProcess', sub: '${allTasks.isEmpty ? 0 : (inProcess * 100 / allTasks.length).round()}%', valueColor: const Color(0xFF8B7CF6)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _tasksForDay.isEmpty
                ? 'No tasks for ${DateFormat('MMM d').format(_selectedDay)}'
                : 'Tasks for these days',
            style: const TextStyle(fontSize: 14, color: Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 10),
          ..._tasksForDay.map((t) => _TaskRow(
            task: t,
            onToggle: () {
              final updated = widget.tasks.map((x) {
                if (x.id == t.id) {
                  return Task(
                    id: x.id, name: x.name, description: x.description,
                    durationMinutes: x.durationMinutes, priority: x.priority,
                    deadline: x.deadline, isDone: !x.isDone,
                  );
                }
                return x;
              }).toList();
              widget.onTasksChanged(updated);
            },
          )),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 0.5, height: 40, color: const Color(0xFF3C3C3E));
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color valueColor;

  const _StatCell({required this.label, required this.value, required this.sub, required this.valueColor});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: valueColor)),
            const SizedBox(width: 2),
            Text(sub, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
          ],
        ),
      ],
    ),
  );
}

class _TaskRow extends StatelessWidget {
  final Task task;
  final VoidCallback onToggle;

  const _TaskRow({required this.task, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final color = task.priority == Priority.high
        ? Colors.red
        : task.priority == Priority.medium
            ? Colors.amber
            : Colors.teal;
    final fmt = DateFormat('HH:mm');
    final dateFmt = DateFormat('dd.MM.yy');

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
          Container(width: 3, height: 56, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.name,
                  style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white,
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                  )),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(task.description, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 12, color: Color(0xFF8E8E93)),
                    const SizedBox(width: 4),
                    Text(task.deadline != null ? fmt.format(task.deadline!) : '--:--',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                    const SizedBox(width: 10),
                    const Icon(Icons.calendar_today_outlined, size: 12, color: Color(0xFF8E8E93)),
                    const SizedBox(width: 4),
                    Text(task.deadline != null ? dateFmt.format(task.deadline!) : '---',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withAlpha(30),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(task.priority.name,
                        style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onToggle,
            child: Container(
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: task.isDone ? Colors.transparent : const Color(0xFF8E8E93), width: 1.5),
                color: task.isDone ? const Color(0xFF30D158) : Colors.transparent,
              ),
              child: task.isDone ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
          ),
        ],
      ),
    );
  }
}
