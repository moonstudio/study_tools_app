import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../models/read_mode.dart';
import '../services/pronunciation_service.dart';
import '../services/word_ocr_service.dart';

class WordDictationPage extends StatefulWidget {
  const WordDictationPage({super.key});

  @override
  State<WordDictationPage> createState() => _WordDictationPageState();
}

class _WordDictationPageState extends State<WordDictationPage> {
  final _imagePicker = ImagePicker();
  final _ocrService = WordOcrService();
  final _pronunciationService = PronunciationService();
  final _random = Random();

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
    await _pronunciationService.configure(speechRate: _speechRate);
    if (!mounted) {
      return;
    }
    setState(() {
      _maleVoiceApplied = _pronunciationService.maleVoiceApplied;
    });
  }

  @override
  void dispose() {
    _ocrService.close();
    _pronunciationService.dispose();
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

      final words = await _ocrService.recognizeWords(imageFile);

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
    final result = await _pronunciationService.speakWordOnce(
      word,
      speechRate: _speechRate,
    );
    _lastPronunciationWasOnline = result.usedOnlineAudio;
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
    await _pronunciationService.stop();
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
