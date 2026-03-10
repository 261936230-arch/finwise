import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';

class Goal {
  final String id;
  final String title;
  final double targetAmount;
  final double currentSavings;

  Goal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentSavings,
  });

  double get progress => targetAmount <= 0 ? 0 : (currentSavings / targetAmount).clamp(0.0, 2.0);
  bool get isCompleted => currentSavings >= targetAmount && targetAmount > 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'targetAmount': targetAmount,
        'currentSavings': currentSavings,
      };

  factory Goal.fromJson(Map<String, dynamic> json) => Goal(
        id: json['id'] as String,
        title: json['title'] as String,
        targetAmount: (json['targetAmount'] as num).toDouble(),
        currentSavings: (json['currentSavings'] as num).toDouble(),
      );
}

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final List<Goal> _goals = [];
  bool _loading = true;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  final _currentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _currentController.dispose();
    super.dispose();
  }

  Future<void> _loadGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('goals_v1');
    if (raw != null) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _goals
        ..clear()
        ..addAll(decoded.map((e) => Goal.fromJson(e as Map<String, dynamic>)));
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_goals.map((g) => g.toJson()).toList());
    await prefs.setString('goals_v1', encoded);
  }

  Future<void> _showAddGoalDialog() async {
    _formKey.currentState?.reset();
    _titleController.clear();
    _targetController.clear();
    _currentController.clear();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceColor,
          title: const Text('New Goal', style: TextStyle(color: Colors.white)),
          content: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _targetController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Target Amount',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter a target amount';
                    final d = double.tryParse(v.replaceAll(',', ''));
                    if (d == null || d <= 0) return 'Enter a positive number';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _currentController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Current Savings',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null; // optional
                    final d = double.tryParse(v.replaceAll(',', ''));
                    if (d == null || d < 0) return 'Enter 0 or more';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                final double target = double.parse(_targetController.text.replaceAll(',', ''));
                final double current = _currentController.text.trim().isEmpty
                    ? 0
                    : double.parse(_currentController.text.replaceAll(',', ''));
                final goal = Goal(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: _titleController.text.trim(),
                  targetAmount: target,
                  currentSavings: current,
                );
                setState(() => _goals.add(goal));
                _saveGoals();
                Navigator.pop(context, true);
              },
              child: const Text('Save Goal'),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goal added')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Goals & Savings Tracker'),
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddGoalDialog,
        backgroundColor: AppColors.primaryColor,
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _goals.isEmpty
              ? const _EmptyGoalsState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _goals.length,
                    itemBuilder: (context, index) {
                      final goal = _goals[index];
                      return _GoalCard(
                        goal: goal,
                        onAddAmount: (id, amountToAdd) async {
                          final i = _goals.indexWhere((g) => g.id == id);
                          if (i == -1) return;
                          final updated = Goal(
                            id: _goals[i].id,
                            title: _goals[i].title,
                            targetAmount: _goals[i].targetAmount,
                            currentSavings: _goals[i].currentSavings + amountToAdd,
                          );
                          setState(() {
                            _goals[i] = updated;
                          });
                          await _saveGoals();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Added PKR ${amountToAdd.toStringAsFixed(0)} to "${updated.title}"')),
                            );
                          }
                        },
                      );
                    },
                ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final Goal goal;
  final Future<void> Function(String id, double amountToAdd) onAddAmount;

  const _GoalCard({required this.goal, required this.onAddAmount});

  @override
  Widget build(BuildContext context) {
    final progress = goal.progress;
    final percentage = (progress * 100).clamp(0, 200).toDouble();
    final isCompleted = goal.isCompleted;

    final Color barColor;
    if (percentage >= 100) {
      barColor = Colors.greenAccent;
    } else if (percentage >= 60) {
      barColor = Colors.orangeAccent;
    } else {
      barColor = AppColors.primaryColor;
    }

    return Card(
      color: AppColors.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    goal.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                        SizedBox(width: 4),
                        Text(
                          'Completed',
                          style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'PKR ${goal.currentSavings.toStringAsFixed(0)} / PKR ${goal.targetAmount.toStringAsFixed(0)}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 10,
                color: Colors.grey.shade800,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                    width: MediaQuery.of(context).size.width * (progress.clamp(0.0, 1.0)),
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${percentage.toStringAsFixed(0)}% saved',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                TextButton.icon(
                  onPressed: () async {
                    // show dialog to add amount
                    final controller = TextEditingController();
                    final result = await showDialog<double?>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: AppColors.surfaceColor,
                        title: const Text('Add to Goal', style: TextStyle(color: Colors.white)),
                        content: TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'Amount',
                            labelStyle: TextStyle(color: Colors.white70),
                          ),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
                          ElevatedButton(
                            onPressed: () {
                              final v = controller.text.trim();
                              final d = double.tryParse(v.replaceAll(',', ''));
                              if (d == null || d <= 0) return;
                              Navigator.pop(ctx, d);
                            },
                            child: const Text('Add'),
                          ),
                        ],
                      ),
                    );

                    if (result != null && result > 0) {
                      await onAddAmount(goal.id, result);
                    }
                  },
                  icon: const Icon(Icons.add, color: Colors.white70, size: 18),
                  label: const Text('Add funds', style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyGoalsState extends StatelessWidget {
  const _EmptyGoalsState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.flag_outlined, color: Colors.white38, size: 40),
            SizedBox(height: 16),
            Text(
              'No goals yet',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            Text(
              'Create savings or payoff goals and track your progress here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
