import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';

class ScheduleScreen extends StatefulWidget {
  final List<Task> tasks;
  final AppSettings settings;

  const ScheduleScreen({super.key, required this.tasks, required this.settings});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  TimeOfDay _workStart = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _workEnd = const TimeOfDay(hour: 18, minute: 0);
  int _breakMinutes = 30;
  bool _loading = false;
  List<ScheduleBlock> _blocks = [];

  String _tod(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _workStart : _workEnd,
    );
    if (picked != null) setState(() => isStart ? _workStart = picked : _workEnd = picked);
  }

  Future<void> _generate() async {
    if (widget.tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add tasks first')));
      return;
    }
    if (widget.settings.apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Set your API key in Profile > Settings')));
      return;
    }
    setState(() { _loading = true; _blocks = []; });
    try {
      final blocks = await AiService.generateSchedule(
        tasks: widget.tasks,
        workStart: _workStart,
        workEnd: _workEnd,
        breakMinutes: _breakMinutes,
        settings: widget.settings,
      );
      setState(() => _blocks = blocks);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _blockColor(ScheduleBlock b) {
    if (b.isBreak) return const Color(0xFF8E8E93);
    final colors = [Colors.teal, const Color(0xFF8B7CF6), Colors.amber, Colors.blue, Colors.pink];
    return colors[b.taskName.codeUnitAt(0) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('h:mm a');
    return Scaffold(
      appBar: AppBar(title: const Text('AI Schedule')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Working hours', style: TextStyle(fontSize: 14, color: Color(0xFF8E8E93))),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _Chip(label: 'Start', value: _tod(_workStart), onTap: () => _pickTime(true))),
            const SizedBox(width: 10),
            Expanded(child: _Chip(label: 'End', value: _tod(_workEnd), onTap: () => _pickTime(false))),
            const SizedBox(width: 10),
            Expanded(child: _Chip(
              label: 'Break',
              value: '$_breakMinutes min',
              onTap: () async {
                final picked = await showModalBottomSheet<int>(
                  context: context,
                  backgroundColor: const Color(0xFF2C2C2E),
                  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                  builder: (_) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 16),
                      const Text('Break duration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                      const SizedBox(height: 8),
                      ...[15, 30, 45, 60].map((o) => ListTile(
                        title: Text('$o minutes', style: const TextStyle(color: Colors.white)),
                        trailing: _breakMinutes == o ? const Icon(Icons.check, color: Color(0xFF8B7CF6)) : null,
                        onTap: () => Navigator.pop(context, o),
                      )),
                      const SizedBox(height: 16),
                    ],
                  ),
                );
                if (picked != null) setState(() => _breakMinutes = picked);
              },
            )),
          ]),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2C2C2E),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: widget.settings.selectedModel.provider == AiProvider.anthropic
                      ? const Color(0xFF8B7CF6).withAlpha(40)
                      : widget.settings.selectedModel.provider == AiProvider.groq
                          ? Colors.green.withAlpha(40)
                          : Colors.blue.withAlpha(40),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    widget.settings.selectedModel.provider == AiProvider.anthropic ? 'An' :
                    widget.settings.selectedModel.provider == AiProvider.groq ? 'Gq' : 'Oi',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.settings.selectedModel.label,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white)),
                  Text(widget.settings.selectedModel.provider.label,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                ],
              )),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.settings.apiKey.isNotEmpty ? Colors.green.withAlpha(30) : Colors.red.withAlpha(30),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.settings.apiKey.isNotEmpty ? 'Key set' : 'No key',
                  style: TextStyle(
                    fontSize: 11,
                    color: widget.settings.apiKey.isNotEmpty ? Colors.green : Colors.red,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _loading ? null : _generate,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF8B7CF6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: _loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.auto_awesome, size: 18),
              label: Text(_loading ? 'Generating...' : 'Generate with AI',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
          if (_blocks.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(
              DateFormat('EEEE, MMMM d').format(DateTime.now()),
              style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
            ),
            const SizedBox(height: 4),
            Text('${_blocks.length} blocks', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 16),
            ..._blocks.map((b) {
              final color = _blockColor(b);
              final dur = b.endTime.difference(b.startTime).inMinutes;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 54,
                      child: Text(fmt.format(b.startTime),
                        style: const TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
                        textAlign: TextAlign.right),
                    ),
                    const SizedBox(width: 12),
                    Column(children: [
                      Container(width: 10, height: 10,
                        decoration: BoxDecoration(
                          color: b.isBreak ? Colors.transparent : color,
                          shape: BoxShape.circle,
                          border: b.isBreak ? Border.all(color: color, width: 1.5) : null,
                        )),
                      Container(width: 2, height: 50, color: color.withAlpha(40)),
                    ]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: b.isBreak ? const Color(0xFF2C2C2E) : color.withAlpha(20),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: color.withAlpha(b.isBreak ? 30 : 60)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.taskName,
                              style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w500,
                                color: b.isBreak ? const Color(0xFF8E8E93) : Colors.white,
                              )),
                            const SizedBox(height: 3),
                            Text('$dur min  ·  ${fmt.format(b.startTime)} – ${fmt.format(b.endTime)}',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF8E8E93))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF8E8E93))),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white)),
      ]),
    ),
  );
}
