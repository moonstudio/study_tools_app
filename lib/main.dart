import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:chinese_english_dictionary/chinese_english_dictionary.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stroke_order_animator/stroke_order_animator.dart';

void main() {
  runApp(const StudyToolsApp());
}

enum ReadMode { ordered, random }

enum MistakeSubject { chinese, math, english, foreignTeacher }

class StudyToolsApp extends StatelessWidget {
  const StudyToolsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '作业小助手M',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F6F1),
        cardTheme: const CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const _quotes = [
    ('学而不思则罔，思而不学则殆。', '孔子'),
    ('书山有路勤为径，学海无涯苦作舟。', '韩愈'),
    ('敏而好学，不耻下问。', '孔子'),
    ('读书破万卷，下笔如有神。', '杜甫'),
    ('少年辛苦终身事，莫向光阴惰寸功。', '杜荀鹤'),
    ('业精于勤，荒于嬉。', '韩愈'),
    ('黑发不知勤学早，白首方悔读书迟。', '颜真卿'),
    ('知之者不如好之者，好之者不如乐之者。', '孔子'),
    ('温故而知新，可以为师矣。', '孔子'),
    ('三人行，必有我师焉。', '孔子'),
    ('知之为知之，不知为不知，是知也。', '孔子'),
    ('学而时习之，不亦说乎。', '孔子'),
    ('工欲善其事，必先利其器。', '孔子'),
    ('己所不欲，勿施于人。', '孔子'),
    ('见贤思齐焉，见不贤而内自省也。', '孔子'),
    ('君子求诸己，小人求诸人。', '孔子'),
    ('不积跬步，无以至千里。', '荀子'),
    ('锲而不舍，金石可镂。', '荀子'),
    ('青，取之于蓝，而青于蓝。', '荀子'),
    ('蓬生麻中，不扶而直。', '荀子'),
    ('路漫漫其修远兮，吾将上下而求索。', '屈原'),
    ('天行健，君子以自强不息。', '周易'),
    ('地势坤，君子以厚德载物。', '周易'),
    ('千里之行，始于足下。', '老子'),
    ('合抱之木，生于毫末。', '老子'),
    ('天下难事，必作于易。', '老子'),
    ('天下大事，必作于细。', '老子'),
    ('玉不琢，不成器；人不学，不知道。', '礼记'),
    ('独学而无友，则孤陋而寡闻。', '礼记'),
    ('博学之，审问之，慎思之，明辨之，笃行之。', '中庸'),
    ('非学无以广才，非志无以成学。', '诸葛亮'),
    ('静以修身，俭以养德。', '诸葛亮'),
    ('少壮不努力，老大徒伤悲。', '汉乐府'),
    ('纸上得来终觉浅，绝知此事要躬行。', '陆游'),
    ('问渠那得清如许？为有源头活水来。', '朱熹'),
    ('勿以恶小而为之，勿以善小而不为。', '刘备'),
    ('宝剑锋从磨砺出，梅花香自苦寒来。', '警世贤文'),
    ('有志者，事竟成。', '后汉书'),
  ];

  @override
  Widget build(BuildContext context) {
    final quote =
        _quotes[DateTime.now().millisecondsSinceEpoch % _quotes.length];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 10),
            Text(
              '',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _QuoteCard(quote: quote.$1, author: quote.$2),
            const SizedBox(height: 20),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.92,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _EntryCard(
                  animal: const _AnimalCardData(
                    emoji: '🐼',
                    label: '朗读熊猫',
                    topColor: Color(0xFFD9F3E6),
                    bottomColor: Color(0xFFF8FFFB),
                  ),
                  title: '单词听写',
                  accentColor: const Color(0xFF2F6F5E),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const WordDictationPage(),
                      ),
                    );
                  },
                ),
                _EntryCard(
                  animal: const _AnimalCardData(
                    emoji: '🦊',
                    label: '组词狐狸',
                    topColor: Color(0xFFFFE2C7),
                    bottomColor: Color(0xFFFFFAF5),
                  ),
                  title: '汉字组词',
                  accentColor: const Color(0xFFB45309),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HanziPhrasePage(),
                      ),
                    );
                  },
                ),
                _EntryCard(
                  animal: const _AnimalCardData(
                    emoji: '🦉',
                    label: '笔顺猫头鹰',
                    topColor: Color(0xFFF1E0CC),
                    bottomColor: Color(0xFFFFFAF5),
                  ),
                  title: '笔顺解析',
                  accentColor: const Color(0xFF8B5E34),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HanziStrokePage(),
                      ),
                    );
                  },
                ),
                _EntryCard(
                  animal: const _AnimalCardData(
                    emoji: '🐿️',
                    label: '错题松鼠',
                    topColor: Color(0xFFFFEDD5),
                    bottomColor: Color(0xFFFFFBF7),
                  ),
                  title: '错题记录',
                  accentColor: const Color(0xFF9A3412),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MistakeNotebookPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.animal,
    required this.title,
    required this.accentColor,
    required this.onTap,
  });

  final _AnimalCardData animal;
  final String title;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Column(
          children: [
            Expanded(
              flex: 7,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: animal.topColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(animal.emoji, style: const TextStyle(fontSize: 54)),
                    const SizedBox(height: 8),
                    Text(
                      animal.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: animal.bottomColor,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(8),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimalCardData {
  const _AnimalCardData({
    required this.emoji,
    required this.label,
    required this.topColor,
    required this.bottomColor,
  });

  final String emoji;
  final String label;
  final Color topColor;
  final Color bottomColor;
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.author});

  final String quote;
  final String author;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '“$quote”',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '- $author',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: const Color(0xFF4B5563)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MistakeItem {
  const MistakeItem({
    required this.id,
    required this.subject,
    required this.imagePath,
    required this.createdAt,
    this.removedAt,
  });

  final String id;
  final MistakeSubject subject;
  final String imagePath;
  final DateTime createdAt;
  final DateTime? removedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject': subject.name,
    'imagePath': imagePath,
    'createdAt': createdAt.toIso8601String(),
    'removedAt': removedAt?.toIso8601String(),
  };

  factory MistakeItem.fromJson(Map<String, dynamic> json) {
    return MistakeItem(
      id: '${json['id']}',
      subject: MistakeSubject.values.firstWhere(
        (item) => item.name == json['subject'],
        orElse: () => MistakeSubject.chinese,
      ),
      imagePath: '${json['imagePath']}',
      createdAt: DateTime.tryParse('${json['createdAt']}') ?? DateTime.now(),
      removedAt: json['removedAt'] == null
          ? null
          : DateTime.tryParse('${json['removedAt']}'),
    );
  }

  MistakeItem copyWith({
    String? id,
    MistakeSubject? subject,
    String? imagePath,
    DateTime? createdAt,
    DateTime? removedAt,
    bool clearRemovedAt = false,
  }) {
    return MistakeItem(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      removedAt: clearRemovedAt ? null : (removedAt ?? this.removedAt),
    );
  }
}

class MistakeNotebookPage extends StatefulWidget {
  const MistakeNotebookPage({super.key});

  @override
  State<MistakeNotebookPage> createState() => _MistakeNotebookPageState();
}

class _MistakeNotebookPageState extends State<MistakeNotebookPage> {
  static const _storageKey = 'mistake_notebook_items_v1';
  static const _shareChannel = MethodChannel('study_tools_app/email_sender');
  static const _pdfChineseFontAsset = 'assets/fonts/NotoSansSC-VF.ttf';

  final _imagePicker = ImagePicker();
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
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey) ?? const [];
    final loaded =
        rawList
            .map((item) => jsonDecode(item) as Map<String, dynamic>)
            .map(MistakeItem.fromJson)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (!mounted) {
      return;
    }

    setState(() {
      _items = loaded;
      _isLoading = false;
      _statusText = loaded.isEmpty
          ? '当前还没有错题记录。'
          : '已整理 ${loaded.length} 条错题记录。';
    });
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = _items.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList(_storageKey, rawList);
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

      final savedPath = await _copyImageToLocal(File(cropped.path));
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

  Future<String> _copyImageToLocal(File source) async {
    final appDir = await getApplicationDocumentsDirectory();
    final mistakeDir = Directory('${appDir.path}/mistakes');
    if (!await mistakeDir.exists()) {
      await mistakeDir.create(recursive: true);
    }

    final extension = source.path.split('.').last;
    final targetPath =
        '${mistakeDir.path}/mistake_${DateTime.now().millisecondsSinceEpoch}.${extension.isEmpty ? 'jpg' : extension}';
    final savedFile = await source.copy(targetPath);
    return savedFile.path;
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
      _statusText = '正在生成 PDF 并打开系统分享面板...';
    });

    try {
      final fontData = await rootBundle.load(_pdfChineseFontAsset);
      final chineseFont = pw.Font.ttf(fontData);
      final document = pw.Document(
        theme: pw.ThemeData.withFont(
          base: chineseFont,
          bold: chineseFont,
          italic: chineseFont,
          boldItalic: chineseFont,
        ),
      );
      final currentItems = List<MistakeItem>.from(_activeItems);
      final titleStyle = pw.TextStyle(font: chineseFont, fontSize: 18);

      for (final item in currentItems) {
        final file = File(item.imagePath);
        if (!await file.exists()) {
          continue;
        }

        final bytes = await file.readAsBytes();
        final image = pw.MemoryImage(bytes);

        document.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${_subjectLabel(item.subject)}错题',
                    style: titleStyle,
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    '记录时间：${item.createdAt.year}-${item.createdAt.month.toString().padLeft(2, '0')}-${item.createdAt.day.toString().padLeft(2, '0')}',
                  ),
                  pw.SizedBox(height: 16),
                  pw.Expanded(
                    child: pw.Center(
                      child: pw.Image(image, fit: pw.BoxFit.contain),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      }

      final appDir = await getApplicationDocumentsDirectory();
      final exportDir = Directory('${appDir.path}/exports');
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }
      final pdfPath =
          '${exportDir.path}/${_subjectLabel(_selectedSubject)}错题集_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final pdfFile = File(pdfPath);
      await pdfFile.writeAsBytes(await document.save());

      await _shareChannel.invokeMethod('shareFile', {
        'subject': '${_subjectLabel(_selectedSubject)}错题集',
        'body': '您好，附件是${_subjectLabel(_selectedSubject)}错题集 PDF，请查收。',
        'attachmentPath': pdfFile.path,
        'attachmentName': pdfFile.uri.pathSegments.isNotEmpty
            ? pdfFile.uri.pathSegments.last
            : 'mistakes.pdf',
      });

      if (!mounted) {
        return;
      }
      setState(() {
        _statusText = '已打开系统分享面板，可选择微信、邮件等应用。';
        _isExporting = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _statusText = '打开分享失败：${error.message ?? error.code}';
        _isExporting = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _statusText = '分享 PDF 失败：$error';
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

class HanziPhrasePage extends StatefulWidget {
  const HanziPhrasePage({super.key});

  @override
  State<HanziPhrasePage> createState() => _HanziPhrasePageState();
}

class _HanziPhrasePageState extends State<HanziPhrasePage> {
  final _phraseController = TextEditingController(text: '学');
  final _dictionary = ChineseEnglishDictionary();
  final _random = Random();

  List<String> _allPhraseCandidates = [];
  List<String> _generatedPhrases = [];
  Set<String> _selectedPhrases = {};
  int _phraseCount = 5;
  int _phraseLength = 2;
  bool _isGeneratingPhrases = false;
  String _phraseStatus = '输入一个汉字后，可生成相关组词。';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _generatePhrases(refreshCandidates: true);
    });
  }

  @override
  void dispose() {
    _phraseController.dispose();
    super.dispose();
  }

  bool _isHanzi(String text) {
    if (text.isEmpty) {
      return false;
    }

    final rune = text.runes.first;
    return (rune >= 0x4E00 && rune <= 0x9FFF) ||
        (rune >= 0x3400 && rune <= 0x4DBF) ||
        (rune >= 0xF900 && rune <= 0xFAFF);
  }

  Future<List<String>> _loadPhraseCandidates(String character) async {
    final onlineMatches = await _loadPhraseCandidatesFromWeb(character);
    if (onlineMatches.isNotEmpty) {
      return onlineMatches;
    }

    return _loadPhraseCandidatesFromDictionary(character);
  }

  Future<List<String>> _loadPhraseCandidatesFromWeb(String character) async {
    try {
      final encodedCharacter = Uri.encodeComponent(character);
      final uri = Uri.parse(
        'https://zuci.gushici.net/${encodedCharacter}_zuci/',
      );
      final response = await http
          .get(
            uri,
            headers: const {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                  '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        return [];
      }

      final matches = RegExp(
        r"<li><a [^>]*>(.*?)</a></li>",
        caseSensitive: false,
      ).allMatches(response.body);

      final seen = <String>{};
      final phrases = <String>[];

      for (final match in matches) {
        final raw = match.group(1);
        if (raw == null) {
          continue;
        }

        final plainText = raw
            .replaceAll(RegExp(r'<[^>]+>'), '')
            .replaceAll('&nbsp;', '')
            .replaceAll(RegExp(r'\s+'), '');

        if (_isValidPhrase(plainText, character, _phraseLength) &&
            seen.add(plainText)) {
          phrases.add(plainText);
        }
      }

      return phrases;
    } catch (_) {
      return [];
    }
  }

  Future<List<String>> _loadPhraseCandidatesFromDictionary(
    String character,
  ) async {
    final entries = await _dictionary.getEntries();
    final seen = <String>{};
    final matches = <String>[];

    for (final entry in entries) {
      if (_isValidPhrase(entry, character, _phraseLength) && seen.add(entry)) {
        matches.add(entry);
      }
    }

    matches.sort((a, b) {
      final lengthCompare = a.length.compareTo(b.length);
      if (lengthCompare != 0) {
        return lengthCompare;
      }
      return a.compareTo(b);
    });
    return matches;
  }

  bool _isValidPhrase(String phrase, String character, int expectedLength) {
    if (!phrase.contains(character)) {
      return false;
    }
    if (phrase == character) {
      return false;
    }
    if (phrase.length != expectedLength) {
      return false;
    }
    if (RegExp(r'[A-Za-z0-9]').hasMatch(phrase)) {
      return false;
    }
    return true;
  }

  Future<void> _generatePhrases({bool refreshCandidates = false}) async {
    final input = _phraseController.text.trim();
    if (input.isEmpty) {
      setState(() {
        _generatedPhrases = [];
        _selectedPhrases = {};
        _phraseStatus = '请先输入一个汉字。';
      });
      return;
    }

    final characters = input.runes.map(String.fromCharCode).toList();
    if (characters.length != 1 || !_isHanzi(characters.first)) {
      setState(() {
        _generatedPhrases = [];
        _selectedPhrases = {};
        _phraseStatus = '目前只支持输入 1 个汉字。';
      });
      return;
    }

    final character = characters.first;
    setState(() {
      _isGeneratingPhrases = true;
      _phraseStatus = refreshCandidates ? '正在生成组词...' : '正在重新生成...';
    });

    try {
      if (refreshCandidates || _allPhraseCandidates.isEmpty) {
        _allPhraseCandidates = await _loadPhraseCandidates(character);
      }

      if (_allPhraseCandidates.isEmpty) {
        setState(() {
          _generatedPhrases = [];
          _selectedPhrases = {};
          _phraseStatus = '暂时没有找到包含“$character”的常见词语。';
          _isGeneratingPhrases = false;
        });
        return;
      }

      final pool = List<String>.from(_allPhraseCandidates)..shuffle(_random);
      final generated = pool.take(_phraseCount).toList()
        ..sort((a, b) {
          final lengthCompare = a.length.compareTo(b.length);
          if (lengthCompare != 0) {
            return lengthCompare;
          }
          return a.compareTo(b);
        });

      setState(() {
        _generatedPhrases = generated;
        _selectedPhrases = generated.toSet();
        _phraseStatus = '已生成 ${generated.length} 个词语，可多选后用于练习。';
        _isGeneratingPhrases = false;
      });
    } catch (error) {
      setState(() {
        _generatedPhrases = [];
        _selectedPhrases = {};
        _phraseStatus = '组词生成失败：$error';
        _isGeneratingPhrases = false;
      });
    }
  }

  void _togglePhraseSelection(String phrase, bool selected) {
    setState(() {
      if (selected) {
        _selectedPhrases.add(phrase);
      } else {
        _selectedPhrases.remove(phrase);
      }
      _phraseStatus = _selectedPhrases.isEmpty
          ? '当前未选择词语。'
          : '已选择 ${_selectedPhrases.length} 个词语。';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('汉字组词')),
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
                      '输入汉字',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phraseController,
                      maxLength: 1,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: '例如：学',
                        counterText: '',
                      ),
                      onSubmitted: (_) =>
                          _generatePhrases(refreshCandidates: true),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment<int>(value: 5, label: Text('5 个')),
                        ButtonSegment<int>(value: 10, label: Text('10 个')),
                      ],
                      selected: {_phraseCount},
                      onSelectionChanged: _isGeneratingPhrases
                          ? null
                          : (values) {
                              setState(() => _phraseCount = values.first);
                              _generatePhrases(refreshCandidates: false);
                            },
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment<int>(value: 2, label: Text('2字')),
                        ButtonSegment<int>(value: 3, label: Text('3字')),
                        ButtonSegment<int>(value: 4, label: Text('4字')),
                      ],
                      selected: {_phraseLength},
                      onSelectionChanged: _isGeneratingPhrases
                          ? null
                          : (values) {
                              setState(() => _phraseLength = values.first);
                              _generatePhrases(refreshCandidates: true);
                            },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isGeneratingPhrases
                                ? null
                                : () =>
                                      _generatePhrases(refreshCandidates: true),
                            icon: const Icon(Icons.playlist_add),
                            label: const Text('生成词语'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                _isGeneratingPhrases ||
                                    _allPhraseCandidates.isEmpty
                                ? null
                                : () => _generatePhrases(
                                    refreshCandidates: false,
                                  ),
                            icon: const Icon(Icons.refresh),
                            label: const Text('重新生成'),
                          ),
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
                    Text(
                      '生成结果',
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
                      child: Text(_phraseStatus),
                    ),
                    const SizedBox(height: 12),
                    if (_isGeneratingPhrases)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_generatedPhrases.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: Text('生成后的词语会显示在这里。')),
                      )
                    else ...[
                      Row(
                        children: [
                          Text(
                            '可选词语',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          Text(
                            '${_selectedPhrases.length} / ${_generatedPhrases.length}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _generatedPhrases.map((phrase) {
                          final selected = _selectedPhrases.contains(phrase);
                          return FilterChip(
                            label: Text(phrase),
                            selected: selected,
                            onSelected: (value) =>
                                _togglePhraseSelection(phrase, value),
                            avatar: selected
                                ? const Icon(Icons.check, size: 18)
                                : const Icon(Icons.add, size: 18),
                          );
                        }).toList(),
                      ),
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
}

class WordDictationPage extends StatefulWidget {
  const WordDictationPage({super.key});

  @override
  State<WordDictationPage> createState() => _WordDictationPageState();
}

class _WordDictationPageState extends State<WordDictationPage> {
  final _imagePicker = ImagePicker();
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final _tts = FlutterTts();
  final _audioPlayer = AudioPlayer();
  final _random = Random();
  final _pronunciationCache = <String, String?>{};

  File? _selectedImage;
  List<String> _words = [];
  Set<String> _selectedWords = {};
  List<String> _readQueue = [];
  ReadMode _readMode = ReadMode.ordered;
  String? _currentWord;
  String _statusText = '选择或拍摄一张英语单词图片';
  int _queuePosition = 0;
  int _intervalSeconds = 3;
  int _repeatCount = 1;
  bool _isBusy = false;
  bool _isReadingAll = false;
  bool _showCurrentWord = false;
  bool _maleVoiceApplied = false;
  bool _lastPronunciationWasOnline = false;
  double _speechRate = 0.42;

  @override
  void initState() {
    super.initState();
    _configureTts();
  }

  Future<void> _configureTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(_speechRate);
    await _tts.setPitch(0.9);
    await _tts.awaitSpeakCompletion(true);
    await _tryUseMaleEnglishVoice();
  }

  Future<void> _tryUseMaleEnglishVoice() async {
    try {
      final voices = await _tts.getVoices;
      if (voices is! List) {
        return;
      }

      Map<String, String>? fallbackEnglishVoice;
      Map<String, String>? maleEnglishVoice;

      for (final item in voices) {
        if (item is! Map) {
          continue;
        }

        final name = '${item['name'] ?? ''}';
        final locale = '${item['locale'] ?? item['language'] ?? ''}';
        final searchable = '$name $locale'.toLowerCase();
        final isEnglish =
            searchable.contains('en-us') || searchable.contains('en_us');
        if (!isEnglish) {
          continue;
        }

        final voice = <String, String>{'name': name, 'locale': locale};
        fallbackEnglishVoice ??= voice;

        final looksMale =
            searchable.contains('male') ||
            searchable.contains('david') ||
            searchable.contains('mark') ||
            searchable.contains('daniel') ||
            searchable.contains('guy') ||
            searchable.contains('george') ||
            searchable.contains('james');

        if (looksMale) {
          maleEnglishVoice = voice;
          break;
        }
      }

      final voice = maleEnglishVoice ?? fallbackEnglishVoice;
      if (voice == null) {
        return;
      }

      await _tts.setVoice(voice);
      _maleVoiceApplied = maleEnglishVoice != null;
    } catch (_) {
      _maleVoiceApplied = false;
    }
  }

  @override
  void dispose() {
    _textRecognizer.close();
    _audioPlayer.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _pickCropAndRecognize(ImageSource source) async {
    setState(() {
      _isBusy = true;
      _statusText = source == ImageSource.camera ? '正在拍照...' : '正在选择图片...';
    });

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 92,
      );

      if (pickedFile == null) {
        _finishWithoutImage('未选择图片');
        return;
      }

      setState(() => _statusText = '请框选要识别的单词区域');
      final croppedFile = await _cropImage(pickedFile.path);

      if (croppedFile == null) {
        _finishWithoutImage('已取消框选');
        return;
      }

      final imageFile = File(croppedFile.path);
      setState(() {
        _selectedImage = imageFile;
        _statusText = '正在识别框选区域内的英文单词...';
      });

      final inputImage = InputImage.fromFile(imageFile);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      final words = _extractEnglishWords(recognizedText.text);

      if (!mounted) {
        return;
      }

      setState(() {
        _words = words;
        _selectedWords = words.toSet();
        _currentWord = null;
        _queuePosition = 0;
        _readQueue = _buildReadQueue(words);
        _statusText = words.isEmpty
            ? '框选区域内没有识别到英文单词'
            : '框选区域识别到 ${words.length} 个单词，已默认全选';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _statusText = '识别失败：$error');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<CroppedFile?> _cropImage(String imagePath) {
    return ImageCropper().cropImage(
      sourcePath: imagePath,
      compressQuality: 95,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: '框选单词区域',
          toolbarColor: const Color(0xFF2F6F5E),
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: const Color(0xFF2F6F5E),
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
          hideBottomControls: false,
        ),
      ],
    );
  }

  void _finishWithoutImage(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isBusy = false;
      _statusText = message;
    });
  }

  List<String> _extractEnglishWords(String text) {
    final matches = RegExp(r"[A-Za-z]+(?:'[A-Za-z]+)?").allMatches(text);
    final words = <String>[];
    final seen = <String>{};

    for (final match in matches) {
      final rawWord = match.group(0);
      if (rawWord == null) {
        continue;
      }

      final word = rawWord.toLowerCase();
      if (word.length < 2 || seen.contains(word)) {
        continue;
      }

      seen.add(word);
      words.add(word);
    }

    return words;
  }

  List<String> get _activeWords =>
      _words.where((word) => _selectedWords.contains(word)).toList();

  List<String> _buildReadQueue(List<String> sourceWords) {
    final queue = List<String>.from(sourceWords);
    if (_readMode == ReadMode.random) {
      queue.shuffle(_random);
    }
    return queue;
  }

  void _refreshQueue() {
    _readQueue = _buildReadQueue(_activeWords);
    _queuePosition = 0;
  }

  void _changeReadMode(ReadMode mode) {
    if (_readMode == mode) {
      return;
    }
    setState(() {
      _readMode = mode;
      _refreshQueue();
      _currentWord = null;
      _statusText = mode == ReadMode.ordered ? '已切换为顺序朗读' : '已切换为随机朗读';
    });
  }

  void _toggleWordSelection(String word, bool selected) {
    setState(() {
      if (selected) {
        _selectedWords.add(word);
      } else {
        _selectedWords.remove(word);
      }
      _refreshQueue();
      _statusText = _selectedWords.isEmpty
          ? '请至少选择一个要朗读的单词'
          : '已选择 ${_selectedWords.length} 个单词';
    });
  }

  void _selectAllWords() {
    setState(() {
      _selectedWords = _words.toSet();
      _refreshQueue();
      _statusText = '已全选 ${_selectedWords.length} 个单词';
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedWords = {};
      _refreshQueue();
      _statusText = '已取消选择';
    });
  }

  Future<void> _speakWordOnce(String word) async {
    final audioUrl = await _getOnlinePronunciationUrl(word);
    await _audioPlayer.stop();
    await _tts.stop();

    if (audioUrl != null) {
      try {
        await _audioPlayer.setUrl(audioUrl);
        await _audioPlayer.play();
        await _audioPlayer.processingStateStream.firstWhere(
          (state) => state == ProcessingState.completed,
        );
        _lastPronunciationWasOnline = true;
        return;
      } catch (_) {
        _lastPronunciationWasOnline = false;
      }
    }

    _lastPronunciationWasOnline = false;
    await _tts.setSpeechRate(_speechRate);
    await _tts.speak(word);
  }

  Future<String?> _getOnlinePronunciationUrl(String word) async {
    final normalizedWord = word.toLowerCase();
    if (_pronunciationCache.containsKey(normalizedWord)) {
      return _pronunciationCache[normalizedWord];
    }

    try {
      final uri = Uri.https(
        'api.dictionaryapi.dev',
        '/api/v2/entries/en/$normalizedWord',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) {
        _pronunciationCache[normalizedWord] = null;
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        _pronunciationCache[normalizedWord] = null;
        return null;
      }

      for (final entry in decoded) {
        if (entry is! Map || entry['phonetics'] is! List) {
          continue;
        }

        for (final phonetic in entry['phonetics']) {
          if (phonetic is! Map) {
            continue;
          }

          final rawAudio = '${phonetic['audio'] ?? ''}'.trim();
          if (rawAudio.isEmpty) {
            continue;
          }

          final audioUrl = rawAudio.startsWith('//')
              ? 'https:$rawAudio'
              : rawAudio.startsWith('http')
              ? rawAudio
              : null;

          if (audioUrl != null) {
            _pronunciationCache[normalizedWord] = audioUrl;
            return audioUrl;
          }
        }
      }
    } catch (_) {
      // Fall back to local TTS when online pronunciation is unavailable.
    }

    _pronunciationCache[normalizedWord] = null;
    return null;
  }

  Future<void> _speakWordRepeated(String word) async {
    for (var i = 0; i < _repeatCount; i += 1) {
      if (!mounted) {
        return;
      }
      await _speakWordOnce(word);
      if (i < _repeatCount - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
      }
    }
  }

  Future<void> _readNextWord() async {
    if (_selectedWords.isEmpty || _isBusy) {
      setState(() => _statusText = '请先选择要朗读的单词');
      return;
    }

    if (_queuePosition >= _readQueue.length) {
      setState(_refreshQueue);
    }

    final word = _readQueue[_queuePosition];
    setState(() {
      _currentWord = word;
      _queuePosition += 1;
      _statusText = '正在朗读第 $_queuePosition / ${_readQueue.length} 个选中单词';
    });

    await _speakWordRepeated(word);
    _updatePronunciationStatus(word);
  }

  Future<void> _repeatCurrentWord() async {
    final word = _currentWord;
    if (word == null || _isBusy) {
      return;
    }
    await _speakWordRepeated(word);
    _updatePronunciationStatus(word);
  }

  Future<void> _readSelectedWords() async {
    if (_selectedWords.isEmpty || _isBusy || _isReadingAll) {
      setState(() => _statusText = '请先选择要朗读的单词');
      return;
    }

    setState(() {
      _isReadingAll = true;
      _refreshQueue();
    });

    try {
      for (var i = 0; i < _readQueue.length; i += 1) {
        if (!mounted || !_isReadingAll) {
          break;
        }

        final word = _readQueue[i];
        setState(() {
          _currentWord = word;
          _queuePosition = i + 1;
          _statusText = '正在朗读第 ${i + 1} / ${_readQueue.length} 个选中单词';
        });

        await _speakWordRepeated(word);
        _updatePronunciationStatus(word);

        if (i < _readQueue.length - 1 && _isReadingAll) {
          await Future<void>.delayed(Duration(seconds: _intervalSeconds));
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isReadingAll = false;
          _statusText = '选中单词朗读已结束';
        });
      }
    }
  }

  void _updatePronunciationStatus(String word) {
    if (!mounted) {
      return;
    }
    setState(() {
      _statusText = _lastPronunciationWasOnline
          ? '已播放 $word 的互联网读音'
          : '未获取到 $word 的互联网读音，已用本机语音兜底';
    });
  }

  Future<void> _stopReading() async {
    await _audioPlayer.stop();
    await _tts.stop();
    setState(() {
      _isReadingAll = false;
      _statusText = '已停止朗读';
    });
  }

  void _clearWords() {
    setState(() {
      _selectedImage = null;
      _words = [];
      _selectedWords = {};
      _readQueue = [];
      _queuePosition = 0;
      _currentWord = null;
      _statusText = '选择或拍摄一张英语单词图片';
    });
  }

  @override
  Widget build(BuildContext context) {
    final canRead = _selectedWords.isNotEmpty && !_isBusy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('英语单词听写'),
        actions: [
          IconButton(
            tooltip: '清空',
            onPressed: _words.isEmpty && _selectedImage == null
                ? null
                : _clearWords,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildImagePanel(),
            const SizedBox(height: 12),
            _buildStatusPanel(),
            const SizedBox(height: 12),
            _buildReadControls(canRead),
            const SizedBox(height: 12),
            _buildWordList(),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePanel() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _selectedImage == null
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8ECE4),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(child: Icon(Icons.crop, size: 48)),
                      )
                    : Image.file(_selectedImage!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isBusy
                        ? null
                        : () => _pickCropAndRecognize(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('拍照框选'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isBusy
                        ? null
                        : () => _pickCropAndRecognize(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('选图框选'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPanel() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isBusy ? Icons.hourglass_top : Icons.check_circle_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _statusText,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            if (_isBusy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.public, size: 20),
                SizedBox(width: 8),
                Expanded(child: Text('优先播放互联网词典读音')),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.record_voice_over, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _maleVoiceApplied ? '本机兜底语音：英文男声' : '本机兜底语音：英文语音',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('当前单词'),
                const Spacer(),
                Switch(
                  value: _showCurrentWord,
                  onChanged: (value) =>
                      setState(() => _showCurrentWord = value),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFD9DED4)),
              ),
              child: Text(
                _currentWord == null
                    ? '尚未开始'
                    : _showCurrentWord
                    ? _currentWord!
                    : '••••••',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadControls(bool canRead) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<ReadMode>(
              segments: const [
                ButtonSegment(
                  value: ReadMode.ordered,
                  icon: Icon(Icons.format_list_numbered),
                  label: Text('顺序'),
                ),
                ButtonSegment(
                  value: ReadMode.random,
                  icon: Icon(Icons.shuffle),
                  label: Text('随机'),
                ),
              ],
              selected: {_readMode},
              onSelectionChanged: _isBusy || _isReadingAll
                  ? null
                  : (values) => _changeReadMode(values.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.timer_outlined),
                const SizedBox(width: 10),
                const Text('单词间隔'),
                const Spacer(),
                DropdownButton<int>(
                  value: _intervalSeconds,
                  items: const [
                    DropdownMenuItem(value: 3, child: Text('3 秒')),
                    DropdownMenuItem(value: 5, child: Text('5 秒')),
                    DropdownMenuItem(value: 10, child: Text('10 秒')),
                  ],
                  onChanged: _isReadingAll
                      ? null
                      : (value) => setState(
                          () => _intervalSeconds = value ?? _intervalSeconds,
                        ),
                ),
              ],
            ),
            Row(
              children: [
                const Icon(Icons.repeat),
                const SizedBox(width: 10),
                const Text('每词重复'),
                const Spacer(),
                DropdownButton<int>(
                  value: _repeatCount,
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('1 次')),
                    DropdownMenuItem(value: 2, child: Text('2 次')),
                    DropdownMenuItem(value: 3, child: Text('3 次')),
                    DropdownMenuItem(value: 5, child: Text('5 次')),
                  ],
                  onChanged: _isReadingAll
                      ? null
                      : (value) => setState(
                          () => _repeatCount = value ?? _repeatCount,
                        ),
                ),
              ],
            ),
            Row(
              children: [
                const Icon(Icons.speed),
                const SizedBox(width: 10),
                const Text('兜底语速'),
                Expanded(
                  child: Slider(
                    value: _speechRate,
                    min: 0.25,
                    max: 0.7,
                    divisions: 9,
                    onChanged: _isReadingAll
                        ? null
                        : (value) => setState(() => _speechRate = value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: canRead && !_isReadingAll ? _readNextWord : null,
                    icon: const Icon(Icons.skip_next),
                    label: const Text('下一个'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canRead && !_isReadingAll && _currentWord != null
                        ? _repeatCurrentWord
                        : null,
                    icon: const Icon(Icons.replay),
                    label: const Text('重复当前'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canRead && !_isReadingAll
                        ? _readSelectedWords
                        : null,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('读选中词'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isReadingAll ? _stopReading : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('停止'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWordList() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '识别结果',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text('${_selectedWords.length} / ${_words.length} 个'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TextButton.icon(
                  onPressed: _words.isEmpty || _isReadingAll
                      ? null
                      : _selectAllWords,
                  icon: const Icon(Icons.select_all),
                  label: const Text('全选'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _words.isEmpty || _isReadingAll
                      ? null
                      : _clearSelection,
                  icon: const Icon(Icons.deselect),
                  label: const Text('取消'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_words.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('框选区域识别到的单词会显示在这里')),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _words.map((word) {
                  final selected = _selectedWords.contains(word);
                  return FilterChip(
                    label: Text(word),
                    selected: selected,
                    onSelected: _isReadingAll
                        ? null
                        : (value) => _toggleWordSelection(word, value),
                    avatar: selected
                        ? const Icon(Icons.check, size: 18)
                        : const Icon(Icons.add, size: 18),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class HanziStrokePage extends StatefulWidget {
  const HanziStrokePage({super.key});

  @override
  State<HanziStrokePage> createState() => _HanziStrokePageState();
}

class _HanziStrokePageState extends State<HanziStrokePage>
    with TickerProviderStateMixin {
  final _textController = TextEditingController(text: '永');
  final _httpClient = http.Client();

  List<String> _characters = const ['永'];
  int _selectedIndex = 0;
  bool _isLoading = true;
  String _statusText = '正在加载汉字笔顺数据...';
  String? _errorText;
  StrokeOrderAnimationController? _animationController;

  @override
  void initState() {
    super.initState();
    _loadCharacter('永');
  }

  @override
  void dispose() {
    _textController.dispose();
    _httpClient.close();
    _animationController?.dispose();
    super.dispose();
  }

  Future<void> _loadCharacter(String character) async {
    setState(() {
      _isLoading = true;
      _errorText = null;
      _statusText = '正在解析“$character”的笔顺...';
    });

    try {
      final json = await downloadStrokeOrder(character, _httpClient);
      final controller = StrokeOrderAnimationController(
        StrokeOrder(json),
        this,
        strokeAnimationSpeed: 1.8,
        showBackground: true,
        showOutline: true,
        showMedian: false,
        strokeColor: const Color(0xFF8B5E34),
        outlineColor: const Color(0xFF1F2937),
        backgroundColor: const Color(0xFFF1DFC6),
        radicalColor: const Color(0xFFDC2626),
      );

      _animationController?.dispose();

      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() {
        _animationController = controller;
        _isLoading = false;
        _statusText = '已解析“$character”，共 ${controller.strokeOrder.nStrokes} 画';
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _animationController?.dispose();
        _animationController = null;
        _isLoading = false;
        _errorText = '暂未找到“$character”的笔顺数据，或当前网络不可用';
        _statusText = '请尝试输入常见汉字，并确认设备可以联网';
      });
    }
  }

  void _submitCharacters() {
    final input = _textController.text.trim();
    final characters = input.runes
        .map(String.fromCharCode)
        .where(_isHanzi)
        .toList();

    if (characters.isEmpty) {
      setState(() {
        _characters = const [];
        _selectedIndex = 0;
        _animationController?.dispose();
        _animationController = null;
        _errorText = '请输入至少一个汉字';
        _statusText = '支持一次输入多个汉字，例如：汉字笔顺';
      });
      return;
    }

    setState(() {
      _characters = characters;
      _selectedIndex = 0;
    });

    _loadCharacter(characters.first);
  }

  bool _isHanzi(String char) {
    if (char.isEmpty) {
      return false;
    }
    final code = char.runes.first;
    return (code >= 0x4E00 && code <= 0x9FFF) ||
        (code >= 0x3400 && code <= 0x4DBF) ||
        (code >= 0xF900 && code <= 0xFAFF);
  }

  void _selectCharacter(int index) {
    if (index == _selectedIndex || index < 0 || index >= _characters.length) {
      return;
    }
    setState(() => _selectedIndex = index);
    _loadCharacter(_characters[index]);
  }

  @override
  Widget build(BuildContext context) {
    final currentCharacter = _characters.isEmpty
        ? null
        : _characters[_selectedIndex];

    return Scaffold(
      appBar: AppBar(title: const Text('汉字笔顺解析')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildInputCard(),
            const SizedBox(height: 12),
            _buildStatusCard(),
            const SizedBox(height: 12),
            if (_characters.length > 1) ...[
              _buildCharacterSelector(),
              const SizedBox(height: 12),
            ],
            if (currentCharacter != null) _buildResultCard(currentCharacter),
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '输入汉字',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: '例如：永、汉、学习',
              ),
              onSubmitted: (_) => _submitCharacters(),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _submitCharacters,
              icon: const Icon(Icons.search),
              label: const Text('解析笔顺'),
            ),
            const SizedBox(height: 8),
            Text(
              '支持一次输入多个汉字，会按顺序逐个查看。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              _errorText == null ? Icons.info_outline : Icons.error_outline,
              color: _errorText == null ? Colors.teal : Colors.red,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _errorText ?? _statusText,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '多字切换',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(_characters.length, (index) {
                final char = _characters[index];
                return ChoiceChip(
                  label: Text(char),
                  selected: index == _selectedIndex,
                  onSelected: (_) => _selectCharacter(index),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(String character) {
    final controller = _animationController;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8D7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    character,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '笔顺结果',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        controller == null
                            ? '暂无笔顺数据'
                            : '当前汉字共 ${controller.strokeOrder.nStrokes} 画，可播放动画查看书写顺序。',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (controller == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('没有可显示的笔顺内容')),
              )
            else ...[
              Center(
                child: StrokeOrderAnimator(
                  controller,
                  key: ValueKey(character),
                  size: const Size(280, 280),
                ),
              ),
              const SizedBox(height: 16),
              _buildControlBar(controller),
              const SizedBox(height: 16),
              _buildStrokeSummary(controller),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildControlBar(StrokeOrderAnimationController controller) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: controller.isAnimating
              ? controller.stopAnimation
              : controller.startAnimation,
          icon: Icon(controller.isAnimating ? Icons.pause : Icons.play_arrow),
          label: Text(controller.isAnimating ? '暂停' : '播放'),
        ),
        OutlinedButton.icon(
          onPressed: controller.nextStroke,
          icon: const Icon(Icons.skip_next),
          label: const Text('下一笔'),
        ),
        OutlinedButton.icon(
          onPressed: controller.previousStroke,
          icon: const Icon(Icons.skip_previous),
          label: const Text('上一笔'),
        ),
        OutlinedButton.icon(
          onPressed: controller.showFullCharacter,
          icon: const Icon(Icons.visibility),
          label: const Text('完整显示'),
        ),
        OutlinedButton.icon(
          onPressed: controller.reset,
          icon: const Icon(Icons.refresh),
          label: const Text('重置'),
        ),
      ],
    );
  }

  Widget _buildStrokeSummary(StrokeOrderAnimationController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD7DDD8)),
      ),
      child: Text(
        '笔画数：${controller.strokeOrder.nStrokes}    '
        '当前进度：第 ${controller.currentStroke.clamp(0, controller.strokeOrder.nStrokes)} 笔',
      ),
    );
  }
}
