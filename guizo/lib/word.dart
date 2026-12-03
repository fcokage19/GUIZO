import 'package:flutter/material.dart';
import 'board.dart';

class word extends StatelessWidget {
  final bool isdaily;
  final int tries;
  const word({super.key, this.isdaily = false, this.tries = 6});

  @override
  Widget build(BuildContext context) => board(
        mode: 0,
        colored: false,
        isdaily: isdaily,
        tries: tries,
        rows: ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM']
            .map((r) => r.split(''))
            .toList(),
      );
}
