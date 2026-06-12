import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../models/mistake_item.dart';
import '../models/mistake_subject.dart';
import '../services/mistake_image_storage.dart';
import '../services/mistake_pdf_exporter.dart';
import '../services/mistake_storage.dart';
import '../services/share_file_service.dart';

class MistakeNotebookPage extends StatefulWidget {
  const MistakeNotebookPage({super.key});

  @override
  State<MistakeNotebookPage> createState() => _MistakeNotebookPageState();
}

class _MistakeNotebookPageState extends State<MistakeNotebookPage> {
  final _imagePicker = ImagePicker();
  final _storage = const MistakeStorage();
  final _imageStorage = const MistakeImageStorage();
  final _pdfExporter = const MistakePdfExporter();
  final _shareFileService = const ShareFileService();
  final _random = Random();

  List<MistakeItem> _items = [];
  MistakeSubject _selectedSubject = MistakeSubject.chinese;
  bool _isLoading = true;
  bool _isExporting = false;
  String _statusText = '拍照或导入图片，开始整理错题。';

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final loaded = await _storage.loadItems();

    if (!mounted) {
      return;
    }

    setState(() {
      _items = loaded;
      _isLoading = false;
      _statusText = loaded.isEmpty
          ? '????????????????'
          : '?????${loaded.length} ??????????';
    });
  }

  Future<void> _saveItems() async {
    await _storage.saveItems(_items);
  }

  String _subjectLabel(MistakeSubject subject) {
    switch (subject) {
      case MistakeSubject.chinese:
        return '语文';
      case MistakeSubject.math:
        return '数学';
      case MistakeSubject.english:
        return '英语';
      case MistakeSubject.foreignTeacher:
        return '外教';
    }
  }

  Color _subjectColor(MistakeSubject subject) {
    switch (subject) {
      case MistakeSubject.chinese:
        return const Color(0xFFB45309);
      case MistakeSubject.math:
        return const Color(0xFF2563EB);
      case MistakeSubject.english:
        return const Color(0xFF2F6F5E);
      case MistakeSubject.foreignTeacher:
        return const Color(0xFF7C3AED);
    }
  }

  List<MistakeItem> get _filteredItems =>
      _items.where((item) => item.subject == _selectedSubject).toList();

  List<MistakeItem> get _activeItems =>
      _filteredItems.where((item) => item.removedAt == null).toList();

  List<MistakeItem> get _removedItems =>
      _filteredItems.where((item) => item.removedAt != null).toList()
        ..sort((a, b) => b.removedAt!.compareTo(a.removedAt!));

  Future<void> _pickAndSaveMistake(ImageSource source) async {
    setState(
      () =>
          _statusText = source == ImageSource.camera ? '正在拍照...' : '正在选择图片...',
    );

    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 95,
      );
      if (picked == null) {
        if (!mounted) {
          return;
        }
        setState(() => _statusText = '已取消选择图片。');
        return;
      }

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        compressQuality: 95,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: '裁剪错题',
            toolbarColor: _subjectColor(_selectedSubject),
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: _subjectColor(_selectedSubject),
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
          ),
        ],
      );

      if (cropped == null) {
        if (!mounted) {
          return;
        }
        setState(() => _statusText = '已取消裁剪。');
        return;
      }

      final savedPath = await _imageStorage.copyToLocal(File(cropped.path));
      final item = MistakeItem(
        id: '${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(9999)}',
        subject: _selectedSubject,
        imagePath: savedPath,
        createdAt: DateTime.now(),
      );

      setState(() {
        _items = [item, ..._items];
        _statusText = '已添加到${_subjectLabel(_selectedSubject)}错题集。';
      });
      await _saveItems();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _statusText = '添加错题失败：$error');
    }
  }

  Future<void> _removeItem(MistakeItem item) async {
    setState(() {
      _items = _items.map((current) {
        if (current.id != item.id) {
          return current;
        }
        return current.copyWith(removedAt: DateTime.now());
      }).toList();
      _statusText = '已将错题移到底部待恢复区域。';
    });
    await _saveItems();
  }

  Future<void> _restoreItem(MistakeItem item) async {
    setState(() {
      _items = _items.map((current) {
        if (current.id != item.id) {
          return current;
        }
        return current.copyWith(clearRemovedAt: true);
      }).toList();
      _statusText = '已放回错题集。';
    });
    await _saveItems();
  }

  Future<void> _shareCurrentSubjectPdf() async {
    if (_activeItems.isEmpty || _isExporting) {
      return;
    }

    setState(() {
      _isExporting = true;
      _statusText = '?????? PDF ??????????????...';
    });

    try {
      final currentItems = List<MistakeItem>.from(_activeItems);
      final pdfFile = await _pdfExporter.exportSubjectPdf(
        items: currentItems,
        subject: _selectedSubject,
        subjectLabel: _subjectLabel,
      );
      await _shareFileService.sharePdf(
        file: pdfFile,
        subject: '${_subjectLabel(_selectedSubject)}???',
        body: '??????${_subjectLabel(_selectedSubject)}??? PDF?????',
      );

      if (!mounted) {
        return;
      }
      setState(() {
        _statusText = '??????????????????????????????????';
        _isExporting = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _statusText = error.message ?? error.code;
        _isExporting = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _statusText = '??? PDF ?????error';
        _isExporting = false;
      });
    }
  }

  Future<void> _openPreview(MistakeItem item) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Text(
                      _subjectLabel(item.subject),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.file(File(item.imagePath), fit: BoxFit.contain),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await _removeItem(item);
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('移除'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('错题记录')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '科目分类',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: MistakeSubject.values.map((subject) {
                        return ChoiceChip(
                          label: Text(_subjectLabel(subject)),
                          selected: subject == _selectedSubject,
                          onSelected: (_) {
                            setState(() => _selectedSubject = subject);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                _pickAndSaveMistake(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera),
                            label: const Text('拍照添加'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _pickAndSaveMistake(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('相册导入'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: _activeItems.isEmpty || _isExporting
                          ? null
                          : _shareCurrentSubjectPdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text(_isExporting ? '正在分享...' : '分享当前科目 PDF'),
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
                    Text(
                      '错题集',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFD7DDD8)),
                      ),
                      child: Text(_statusText),
                    ),
                    const SizedBox(height: 12),
                    if (_isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_filteredItems.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text('当前科目还没有错题记录。')),
                      )
                    else ...[
                      if (_activeItems.isNotEmpty)
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _activeItems.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = _activeItems[index];
                            return _buildMistakeTile(
                              item: item,
                              borderColor: const Color(0xFFD7DDD8),
                              trailing: IconButton(
                                onPressed: () => _removeItem(item),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            );
                          },
                        ),
                      if (_removedItems.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          '已移除',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF15803D),
                              ),
                        ),
                        const SizedBox(height: 10),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _removedItems.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = _removedItems[index];
                            return _buildMistakeTile(
                              item: item,
                              borderColor: const Color(0xFF22C55E),
                              backgroundColor: const Color(0xFFF0FDF4),
                              trailing: TextButton.icon(
                                onPressed: () => _restoreItem(item),
                                icon: const Icon(Icons.undo),
                                label: const Text('放回'),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMistakeTile({
    required MistakeItem item,
    required Widget trailing,
    required Color borderColor,
    Color backgroundColor = Colors.white,
  }) {
    final file = File(item.imagePath);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _openPreview(item),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: file.existsSync()
                  ? Image.file(file, width: 72, height: 72, fit: BoxFit.cover)
                  : Container(
                      width: 72,
                      height: 72,
                      color: const Color(0xFFF3F4F6),
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _subjectLabel(item.subject),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${item.createdAt.year}-${item.createdAt.month.toString().padLeft(2, '0')}-${item.createdAt.day.toString().padLeft(2, '0')} ${item.createdAt.hour.toString().padLeft(2, '0')}:${item.createdAt.minute.toString().padLeft(2, '0')}',
                  ),
                  if (item.removedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '已移除，支持重新放回错题集',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF15803D),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
