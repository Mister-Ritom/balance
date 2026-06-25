import 'package:flutter/material.dart';

class HomeChartBar {
  const HomeChartBar({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.amountLabel,
    required this.heightFactor,
    required this.barBg,
    required this.barFill,
    this.dashedOutline = false,
    this.dashedColor,
    this.amountColor,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String amountLabel;
  final double heightFactor; // 0..1
  final Color barBg;
  final Color barFill;
  final bool dashedOutline;
  final Color? dashedColor;
  final Color? amountColor;
}

class TodayTxn {
  const TodayTxn({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
  });

  final String title;
  final String subtitle;
  final String amount;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
}

