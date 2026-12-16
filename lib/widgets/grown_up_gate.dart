import 'dart:math';

import 'package:flutter/material.dart';

import '../core/palette.dart';
import 'common.dart';

/// A times-table question small children cannot answer. Stands before
/// settings that matter and before anything that leaves the game.
class GrownUpQuestion extends StatefulWidget {
  const GrownUpQuestion({super.key, required this.onAnswer});
  final ValueChanged<bool> onAnswer;
  @override
  State<GrownUpQuestion> createState() => _GrownUpQuestionState();
}

class _GrownUpQuestionState extends State<GrownUpQuestion> {
  late final int _a, _b;
  late final List<int> _answers;

  @override
  void initState() {
    super.initState();
    final r = Random();
    _a = 6 + r.nextInt(4);
    _b = 6 + r.nextInt(4);
    _answers = {_a * _b, _a * _b + 2, _a * _b - 3, _a * _b + 10}.toList()
      ..shuffle(r);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('Grown-ups only', style: TextStyle(fontSize: 48)),
      Text('$_a × $_b = ?', style: const TextStyle(fontSize: 100)),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final n in _answers)
            WordButton(
              '$n',
              Palette.cheese,
              () => widget.onAnswer(n == _a * _b),
            ),
        ],
      ),
    ],
  );
}

/// Only used where a grown-up is reading.
class WordButton extends StatelessWidget {
  const WordButton(this.text, this.color, this.onTap, {super.key});
  final String text;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Squishy(
      label: text,
      onTap: onTap,
      child: Paper(
        color: color,
        radius: 36,
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: Text(text, style: const TextStyle(fontSize: 52)),
      ),
    ),
  );
}
