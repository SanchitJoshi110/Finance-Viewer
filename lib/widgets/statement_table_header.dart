import 'package:flutter/material.dart';

class StatementTableHeader extends StatelessWidget {
  final double horizontalPadding;
  final bool showBalanceColumn;

  const StatementTableHeader({
    super.key,
    this.horizontalPadding = 16,
    this.showBalanceColumn = false,
  });

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: Colors.black54,
      letterSpacing: 0.4,
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
      child: Row(
        children: [
          const Expanded(flex: 2, child: Text('DATE', style: style)),
          Expanded(flex: showBalanceColumn ? 3 : 4, child: const Text('PARTICULARS', style: style)),
          const Expanded(
            flex: 2,
            child: Text('DEBIT', style: style, textAlign: TextAlign.right),
          ),
          const Expanded(
            flex: 2,
            child: Text('CREDIT', style: style, textAlign: TextAlign.right),
          ),
          if (showBalanceColumn)
            const Expanded(
              flex: 2,
              child: Text('BALANCE', style: style, textAlign: TextAlign.right),
            ),
        ],
      ),
    );
  }
}
