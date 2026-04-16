import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/storage_service.dart';
import 'task_screen.dart';
import 'calendar_screen.dart';
import 'schedule_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  List<Task> _tasks = [];
  AppSettings _settings = AppSettings();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tasks = await StorageService.loadTasks();
    final settings = await StorageService.loadSettings();
    setState(() {
      _tasks = tasks.isNotEmpty
          ? tasks
          : [
              Task(name: 'Ticketing API Laravel', description: 'I need to make API using laravel 12 for ticketing app', durationMinutes: 120, priority: Priority.medium, deadline: DateTime(2026, 4, 8, 18, 0)),
              Task(name: 'Build Flutter App', description: 'After creating the API I need to make the flutter mobile...', durationMinutes: 240, priority: Priority.high, deadline: DateTime(2026, 4, 8, 23, 0)),
            ];
      _settings = settings;
      _loaded = true;
    });
  }

  void _onTasksChanged(List<Task> tasks) {
    setState(() => _tasks = tasks);
    StorageService.saveTasks(tasks);
  }

  void _onSettingsChanged(AppSettings s) {
    setState(() => _settings = s);
    StorageService.saveSettings(s);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final screens = [
      TaskScreen(tasks: _tasks, onTasksChanged: _onTasksChanged, settings: _settings),
      CalendarScreen(tasks: _tasks, onTasksChanged: _onTasksChanged, settings: _settings),
      ScheduleScreen(tasks: _tasks, settings: _settings),
      SettingsScreen(settings: _settings, onSettingsChanged: _onSettingsChanged),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFF3C3C3E), width: 0.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Task',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              label: 'Calendar',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_outlined),
              label: 'Schedule',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
      floatingActionButton: _tab <= 1
          ? FloatingActionButton(
              onPressed: () => _showAddTask(context),
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              elevation: 4,
              child: const Icon(Icons.add, size: 28),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Future<void> _showAddTask(BuildContext context) async {
    final task = await showModalBottomSheet<Task>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2C2C2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _AddTaskSheet(),
    );
    if (task != null) {
      _onTasksChanged([..._tasks, task]);
    }
  }
}

class _AddTaskSheet extends StatefulWidget {
  const _AddTaskSheet();

  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  int _duration = 60;
  Priority _priority = Priority.medium;
  DateTime? _deadline;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
    );
    if (time != null) {
      setState(() => _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute));
    }
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, Task(
      name: name,
      description: _descCtrl.text.trim(),
      durationMinutes: _duration,
      priority: _priority,
      deadline: _deadline,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: const Color(0xFF8E8E93), borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 20),
          const Text('New Task', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 16),
          TextField(controller: _nameCtrl, autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(hintText: 'Task name')),
          const SizedBox(height: 12),
          TextField(controller: _descCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(hintText: 'Description (optional)'),
            maxLines: 2),
          const SizedBox(height: 16),
          Text('Duration: $_duration min', style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13)),
          Slider(
            value: _duration.toDouble(), min: 15, max: 240, divisions: 15,
            label: '$_duration min',
            activeColor: const Color(0xFF8B7CF6),
            onChanged: (v) => setState(() => _duration = v.round()),
          ),
          const SizedBox(height: 8),
          Row(
            children: Priority.values.map((p) {
              final color = p == Priority.high ? Colors.red : p == Priority.medium ? Colors.amber : Colors.teal;
              final selected = _priority == p;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _priority = p),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? color.withAlpha(40) : const Color(0xFF3C3C3E),
                      borderRadius: BorderRadius.circular(20),
                      border: selected ? Border.all(color: color.withAlpha(120)) : null,
                    ),
                    child: Text(p.name[0].toUpperCase() + p.name.substring(1),
                      style: TextStyle(color: selected ? color : const Color(0xFF8E8E93), fontSize: 13, fontWeight: FontWeight.w500)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _pickDeadline,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF3C3C3E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time, size: 16, color: Color(0xFF8E8E93)),
                  const SizedBox(width: 8),
                  Text(
                    _deadline != null
                        ? '${_deadline!.hour.toString().padLeft(2,'0')}:${_deadline!.minute.toString().padLeft(2,'0')}  ${_deadline!.day.toString().padLeft(2,'0')}.${_deadline!.month.toString().padLeft(2,'0')}.${_deadline!.year.toString().substring(2)}'
                        : 'Set deadline (optional)',
                    style: TextStyle(
                      color: _deadline != null ? Colors.white : const Color(0xFF8E8E93),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF8B7CF6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Add Task', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
