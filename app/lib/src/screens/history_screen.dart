import 'dart:io';

import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/history_controller.dart';

enum _HistoryFilter { all, images, videos }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.history});

  final HistoryController history;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;
  @override
  void initState() {
    super.initState();
    widget.history.refresh();
  }

  Future<void> _openFolder(Directory dir) async {
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    if (Platform.isWindows) {
      await Process.start(
        'explorer',
        [dir.path],
        mode: ProcessStartMode.detached,
      );
    } else if (Platform.isMacOS) {
      await Process.start('open', [dir.path], mode: ProcessStartMode.detached);
    } else {
      await Process.start(
        'xdg-open',
        [dir.path],
        mode: ProcessStartMode.detached,
      );
    }
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  Future<void> _openFile(String path) async {
    if (Platform.isWindows) {
      await Process.start(
        'explorer',
        [path],
        mode: ProcessStartMode.detached,
      );
    } else if (Platform.isMacOS) {
      await Process.start('open', [path], mode: ProcessStartMode.detached);
    } else {
      await Process.start('xdg-open', [path], mode: ProcessStartMode.detached);
    }
  }

  void _showPreview(BuildContext context, CaptureEntry entry) {
    if (entry.isVideo) {
      _openFile(entry.path);
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.fileName,
                        style: Theme.of(context).textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Image.file(File(entry.path), fit: BoxFit.contain),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, CaptureEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir captura?'),
        content: Text('O arquivo "${entry.fileName}" será apagado do disco.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.history.deleteEntry(entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.history,
      builder: (context, _) {
        final h = widget.history;
        final filtered = switch (_filter) {
          _HistoryFilter.all => h.entries,
          _HistoryFilter.images =>
            h.entries.where((e) => !e.isVideo).toList(),
          _HistoryFilter.videos =>
            h.entries.where((e) => e.isVideo).toList(),
        };
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Histórico (${filtered.length})',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          h.directory.path,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Atualizar lista',
                    onPressed: h.isLoading ? null : h.refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _openFolder(h.directory),
                    icon: const Icon(Icons.folder_open_outlined, size: 18),
                    label: const Text('Abrir pasta'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<_HistoryFilter>(
                segments: const [
                  ButtonSegment(
                    value: _HistoryFilter.all,
                    label: Text('Tudo'),
                  ),
                  ButtonSegment(
                    value: _HistoryFilter.images,
                    label: Text('Imagens'),
                  ),
                  ButtonSegment(
                    value: _HistoryFilter.videos,
                    label: Text('Vídeos'),
                  ),
                ],
                selected: {_filter},
                onSelectionChanged: (next) {
                  setState(() => _filter = next.first);
                },
              ),
              const SizedBox(height: 16),
              if (h.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    h.errorMessage!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              Expanded(
                child: h.isLoading && h.entries.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.photo_library_outlined,
                              size: 48,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Nenhuma captura encontrada',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Use Ctrl+S para screenshot ou Ctrl+R para gravar.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 260,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.82,
                            ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final entry = filtered[index];
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _showPreview(context, entry),
                                    child: Container(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      child: entry.isVideo
                                          ? Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.videocam_rounded,
                                                  size: 44,
                                                  color: theme
                                                      .colorScheme
                                                      .primary,
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  'VÍDEO',
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: theme
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            )
                                          : Image.file(
                                              File(entry.path),
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  const Center(
                                                    child: Icon(
                                                      Icons
                                                          .broken_image_outlined,
                                                    ),
                                                  ),
                                            ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    10,
                                    8,
                                    6,
                                    8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.deviceLabel,
                                              style: theme.textTheme.labelLarge,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              '${_formatDate(entry.modifiedAt)} · ${entry.formattedSize}',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Copiar caminho',
                                        iconSize: 18,
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(text: entry.path),
                                          );
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Caminho copiado.',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.copy),
                                      ),
                                      IconButton(
                                        tooltip: 'Excluir',
                                        iconSize: 18,
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            _confirmDelete(context, entry),
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
