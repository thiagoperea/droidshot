import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/material.dart';

import '../state/settings_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _outputDirController;
  late final TextEditingController _adbPathController;
  late final TextEditingController _scrcpyPathController;

  @override
  void initState() {
    super.initState();
    final current = widget.settings.settings;
    _outputDirController = TextEditingController(
      text: CaptureFiles.resolveDirectory(current.effectiveOutputDir).path,
    );
    _adbPathController = TextEditingController(text: current.effectiveAdbPath);
    _scrcpyPathController = TextEditingController(
      text: current.effectiveScrcpyPath,
    );
    _runToolCheck();
  }

  Future<void> _runToolCheck() async {
    await widget.settings.checkTools(
      adbPath: _adbPathController.text,
      scrcpyPath: _scrcpyPathController.text,
    );
    if (!mounted) return;

    final adbResolved = widget.settings.adbStatus?.resolvedPath;
    if (_adbPathController.text.trim() == 'adb' && adbResolved != null) {
      _adbPathController.text = adbResolved;
    }

    final scrcpyResolved = widget.settings.scrcpyStatus?.resolvedPath;
    if (_scrcpyPathController.text.trim() == 'scrcpy' &&
        scrcpyResolved != null) {
      _scrcpyPathController.text = scrcpyResolved;
    }
  }

  @override
  void dispose() {
    _outputDirController.dispose();
    _adbPathController.dispose();
    _scrcpyPathController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final defaultDir = CaptureFiles.defaultDirectory().path;
    final rawDir = _outputDirController.text.trim();
    final next = widget.settings.settings.copyWith(
      outputDir: rawDir == defaultDir ? null : rawDir,
      clearOutputDir: rawDir.isEmpty || rawDir == defaultDir,
      adbPath: _adbPathController.text,
      scrcpyPath: _scrcpyPathController.text,
    );
    await widget.settings.save(next);
    await _runToolCheck();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Configurações salvas.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultDir = CaptureFiles.defaultDirectory().path;

    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text('Configurações', style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pasta de capturas',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _outputDirController,
                                decoration: InputDecoration(
                                  labelText: 'Diretório de saída',
                                  hintText: defaultDir,
                                  border: const OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () {
                                _outputDirController.text = defaultDir;
                              },
                              child: const Text('Usar padrão'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ferramentas (adb e scrcpy)',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: s.isCheckingTools ? null : _runToolCheck,
                              icon: const Icon(Icons.build_outlined, size: 16),
                              label: Text(
                                s.isCheckingTools
                                    ? 'Testando...'
                                    : 'Testar ferramentas',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _adbPathController,
                          decoration: const InputDecoration(
                            labelText: 'Caminho do adb',
                            hintText: 'adb',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        if (s.adbStatus != null) ...[
                          const SizedBox(height: 6),
                          _ToolStatusRow(status: s.adbStatus!),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _scrcpyPathController,
                          decoration: const InputDecoration(
                            labelText: 'Caminho do scrcpy',
                            hintText: 'scrcpy',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        if (s.scrcpyStatus != null) ...[
                          const SizedBox(height: 6),
                          _ToolStatusRow(status: s.scrcpyStatus!),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: s.isSaving ? null : _save,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      s.isSaving ? 'Salvando...' : 'Salvar configurações',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ToolStatusRow extends StatelessWidget {
  const _ToolStatusRow({required this.status});

  final ToolStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = status.available
        ? theme.colorScheme.primary
        : theme.colorScheme.error;

    return Row(
      children: [
        Icon(
          status.available ? Icons.check_circle_outline : Icons.error_outline,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            status.summary,
            style: theme.textTheme.bodySmall?.copyWith(color: color),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
