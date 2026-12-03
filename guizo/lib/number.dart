import 'package:flutter/material.dart';
import 'board.dart';

class number extends StatelessWidget {
  final bool isdaily;
  final int tries;
  const number({super.key, this.isdaily = false, this.tries = 6});

  @override
  Widget build(BuildContext context) => board(
        mode: 2,
        colored: false,
        isdaily: isdaily,
        tries: tries,
        rows: ['01234', '56789'].map((r) => r.split('')).toList(),
      );
}
