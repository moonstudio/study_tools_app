import 'package:flutter/material.dart';

import '../hanzi_phrase/pages/hanzi_phrase_page.dart';
import '../hanzi_stroke/pages/hanzi_stroke_page.dart';
import '../mistakes/pages/mistake_notebook_page.dart';
import '../word_dictation/pages/word_dictation_page.dart';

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
