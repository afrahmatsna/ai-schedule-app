import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  final void Function(AppSettings) onSettingsChanged;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiKeyCtrl;
  late AiModel _selectedModel;
  bool _obscure = true;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl = TextEditingController(text: widget.settings.apiKey);
    _selectedModel = widget.settings.selectedModel;
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final updated = AppSettings(
      apiKey: _apiKeyCtrl.text.trim(),
      selectedModel: _selectedModel,
    );
    widget.onSettingsChanged(updated);
    setState(() => _saved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
    FocusScope.of(context).unfocus();
  }

  Color _providerColor(AiProvider p) {
    switch (p) {
      case AiProvider.anthropic:
        return const Color(0xFF8B7CF6);
      case AiProvider.groq:
        return const Color(0xFF00C853);
      case AiProvider.openai:
        return const Color(0xFF10A37F);
      case AiProvider.gemini:
        return const Color(0xFF4285F4);
    }
  }

  String _providerKeyUrl(AiProvider p) {
    switch (p) {
      case AiProvider.anthropic:
        return 'console.anthropic.com';
      case AiProvider.groq:
        return 'console.groq.com  (FREE)';
      case AiProvider.openai:
        return 'platform.openai.com';
      case AiProvider.gemini:
        return 'aistudio.google.com  (FREE)';
    }
  }

  Map<AiProvider, List<AiModel>> get _grouped {
    final m = <AiProvider, List<AiModel>>{};
    for (final model in kAiModels) {
      m.putIfAbsent(model.provider, () => []).add(model);
    }
    return m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF8B7CF6).withAlpha(40),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('AJ',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8B7CF6))),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text('My Account',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
          const SizedBox(height: 32),
          const _SectionLabel('API Key'),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2C2C2E),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active provider: ${_selectedModel.provider.label}',
                  style: TextStyle(
                      fontSize: 12,
                      color: _providerColor(_selectedModel.provider)),
                ),
                const SizedBox(height: 4),
                Text(
                  'Get key at: ${_providerKeyUrl(_selectedModel.provider)}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _apiKeyCtrl,
            obscureText: _obscure,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Paste your API key here',
              suffixIcon: IconButton(
                icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: const Color(0xFF8E8E93),
                    size: 20),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor:
                    _saved ? Colors.green : const Color(0xFF8B7CF6),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(_saved ? Icons.check : Icons.save_outlined, size: 18),
              label: Text(_saved ? 'Saved!' : 'Save API Key',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 28),
          const _SectionLabel('AI Provider & Model'),
          const SizedBox(height: 10),
          ..._grouped.entries.map((entry) {
            final provider = entry.key;
            final models = entry.value;
            final color = _providerColor(provider);
            final isFree = provider == AiProvider.groq || provider == AiProvider.gemini;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Row(children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                              color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(provider.label,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: color)),
                      const Spacer(),
                      if (isFree)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.withAlpha(30),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('FREE',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.green,
                                  fontWeight: FontWeight.w700)),
                        ),
                    ]),
                  ),
                  ...models.map((m) {
                    final selected = _selectedModel.id == m.id;
                    return InkWell(
                      onTap: () {
                        setState(() => _selectedModel = m);
                        final updated = AppSettings(
                            apiKey: _apiKeyCtrl.text.trim(),
                            selectedModel: m);
                        widget.onSettingsChanged(updated);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? color
                                    : const Color(0xFF8E8E93),
                                width: selected ? 2 : 1.5,
                              ),
                            ),
                            child: selected
                                ? Center(
                                    child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                            color: color,
                                            shape: BoxShape.circle)))
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.label,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white)),
                                Text(m.id,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF8E8E93))),
                              ],
                            ),
                          ),
                        ]),
                      ),
                    );
                  }),
                  const SizedBox(height: 4),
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.white));
}
