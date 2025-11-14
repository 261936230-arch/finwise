import 'package:flutter/material.dart';

class AnalyticsScreen extends StatelessWidget {
  final List<Map<String, dynamic>> transactions;

  const AnalyticsScreen({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    // Compute spending by category (expenses only)
    final Map<String, double> categorySpending = {};
    double totalExpenses = 0.0;
    double totalIncome = 0.0;

    for (final tx in transactions) {
      final amt = (tx['amount'] as num).toDouble();
      final cat = (tx['category'] as String?) ?? 'Other';
      if (amt < 0) {
        final abs = amt.abs();
        categorySpending[cat] = (categorySpending[cat] ?? 0) + abs;
        totalExpenses += abs;
      } else {
        totalIncome += amt;
      }
    }

    // Sort categories by spending desc
    final sortedCategories = categorySpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final headingStyle = const TextStyle(color: Colors.white, fontSize: 20, fontFamily: 'Inter', fontWeight: FontWeight.w600);
    final bodyStyle = const TextStyle(color: Colors.white, fontSize: 14, fontFamily: 'Inter');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Analytics'),
        backgroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Summary', style: headingStyle),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Income', style: bodyStyle.copyWith(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Text('PKR ${totalIncome.toStringAsFixed(2)}', style: bodyStyle.copyWith(fontWeight: FontWeight.w700, fontSize: 18)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Expenses', style: bodyStyle.copyWith(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Text('PKR ${totalExpenses.toStringAsFixed(2)}', style: bodyStyle.copyWith(fontWeight: FontWeight.w700, fontSize: 18)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
              // --- Monthly trend (last 6 months) ---
              Text('Monthly Trend', style: headingStyle.copyWith(fontSize: 16)),
              const SizedBox(height: 12),

              // Build last-6-month labels and totals derived from transactions
              Builder(builder: (context) {
                final now = DateTime.now();
                final lastMonths = List.generate(6, (i) {
                  final dt = DateTime(now.year, now.month - (5 - i));
                  return DateTime(dt.year, dt.month);
                });

                // map 'Nov' etc from transaction date strings like '2 Nov'
                final monthLabels = lastMonths.map((d) => _shortMonth(d.month)).toList();

                final Map<String, double> monthTotals = {for (var m in monthLabels) m: 0.0};
                for (final tx in transactions) {
                  final rawDate = (tx['date'] as String?) ?? '';
                  final parts = rawDate.split(' ');
                  if (parts.length >= 2) {
                    final mon = parts[1];
                    if (monthTotals.containsKey(mon)) {
                      monthTotals[mon] = monthTotals[mon]! + (tx['amount'] as num).toDouble();
                    }
                  }
                }

                final values = monthLabels.map((m) => monthTotals[m] ?? 0.0).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 140, child: TimeSeriesChart(labels: monthLabels, values: values)),
                    const SizedBox(height: 12),
                  ],
                );
              }),

              Text('Spending by Category', style: headingStyle.copyWith(fontSize: 16)),
              const SizedBox(height: 12),

              if (sortedCategories.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(12)),
                  child: Text('No expenses to show', style: bodyStyle),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: sortedCategories.length,
                    itemBuilder: (context, index) {
                      final entry = sortedCategories[index];
                      final percent = totalExpenses > 0 ? (entry.value / totalExpenses) : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(10)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(entry.key, style: bodyStyle.copyWith(fontWeight: FontWeight.w600)),
                                  Text('PKR ${entry.value.toStringAsFixed(2)}', style: bodyStyle.copyWith(color: Colors.white70)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Simple bar
                              LayoutBuilder(builder: (context, constraints) {
                                final maxWidth = constraints.maxWidth;
                                final barWidth = maxWidth * percent;
                                return Stack(
                                  children: [
                                    Container(height: 10, decoration: BoxDecoration(color: Colors.grey.shade800, borderRadius: BorderRadius.circular(6))),
                                    Container(width: barWidth, height: 10, decoration: BoxDecoration(color: const Color(0xFF3498DB), borderRadius: BorderRadius.circular(6))),
                                  ],
                                );
                              }),
                              const SizedBox(height: 6),
                              Text('${(percent * 100).toStringAsFixed(1)}%', style: bodyStyle.copyWith(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Helpers and small chart widget ---
String _shortMonth(int month) {
  const names = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return names[month - 1];
}

class TimeSeriesChart extends StatelessWidget {
  final List<String> labels;
  final List<double> values;

  const TimeSeriesChart({super.key, required this.labels, required this.values});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Card(
        color: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: LayoutBuilder(builder: (context, constraints) {
            return CustomPaint(
              size: Size(constraints.maxWidth, 120),
              painter: _TimeSeriesPainter(labels: labels, values: values),
            );
          }),
        ),
      ),
    );
  }
}

class _TimeSeriesPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;

  _TimeSeriesPainter({required this.labels, required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final paintLine = Paint()
      ..color = const Color(0xFF3498DB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

  final paintFill = Paint()..color = const Color(0xFF3498DB).withValues(alpha: 0.12);
    final paintAxis = Paint()..color = Colors.white12;

    final double maxVal = (values.isEmpty) ? 1 : values.map((v) => v.abs()).fold(0.0, (a, b) => a > b ? a : b);
    final double normMax = maxVal == 0 ? 1 : maxVal;

    final stepX = size.width / (values.length - 1 == 0 ? 1 : (values.length - 1));

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final v = values[i];
      final dx = stepX * i;
      final dy = size.height - ((v.abs() / normMax) * (size.height - 20)) - 10; // padding
      points.add(Offset(dx, dy));
    }

    // draw axis line
    canvas.drawLine(Offset(0, size.height - 10), Offset(size.width, size.height - 10), paintAxis);

    // fill area
    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, size.height - 10);
      for (final p in points) {
        path.lineTo(p.dx, p.dy);
      }
      path.lineTo(points.last.dx, size.height - 10);
      path.close();
      canvas.drawPath(path, paintFill);
    }

    // draw line
    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, paintLine);
    } else if (points.length == 1) {
      canvas.drawCircle(points.first, 3, paintLine);
    }

    // draw labels
    final tp = TextPainter(textDirection: TextDirection.ltr);
    final labelStyle = const TextStyle(color: Colors.white70, fontSize: 10);
    for (int i = 0; i < labels.length; i++) {
      final txt = labels[i];
      tp.text = TextSpan(text: txt, style: labelStyle);
      tp.layout();
      final dx = (points.isNotEmpty) ? points[i].dx - tp.width / 2 : (i * stepX) - tp.width / 2;
      tp.paint(canvas, Offset(dx.clamp(0, size.width - tp.width), size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
