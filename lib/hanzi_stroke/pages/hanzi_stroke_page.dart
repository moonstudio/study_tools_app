import 'package:flutter/material.dart';
import 'package:stroke_order_animator/stroke_order_animator.dart';

import '../services/stroke_order_service.dart';

class HanziStrokePage extends StatefulWidget {
  const HanziStrokePage({super.key});

  @override
  State<HanziStrokePage> createState() => _HanziStrokePageState();
}

class _HanziStrokePageState extends State<HanziStrokePage>
    with TickerProviderStateMixin {
  final _textController = TextEditingController(text: '永');
  final _strokeOrderService = StrokeOrderService();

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
    _strokeOrderService.dispose();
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
      final strokeOrder = await _strokeOrderService.loadCharacter(character);
      final controller = StrokeOrderAnimationController(
        strokeOrder,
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
