import 'dart:math';

import 'package:flutter/material.dart';

import '../services/phrase_service.dart';

class HanziPhrasePage extends StatefulWidget {
  const HanziPhrasePage({super.key});

  @override
  State<HanziPhrasePage> createState() => _HanziPhrasePageState();
}

class _HanziPhrasePageState extends State<HanziPhrasePage> {
  final _phraseController = TextEditingController(text: '学');
  final _phraseService = PhraseService();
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
    if (characters.length != 1 || !isHanzi(characters.first)) {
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
        _allPhraseCandidates = await _phraseService.loadPhraseCandidates(
          character: character,
          phraseLength: _phraseLength,
        );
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
