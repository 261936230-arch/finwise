import 'package:flutter/material.dart';
import '../theme.dart';

class BudgetSettingsScreen extends StatefulWidget {
  final double currentMonthlyLimit;
  final double totalExpenses;
  const BudgetSettingsScreen({
    super.key,
    required this.currentMonthlyLimit,
    required this.totalExpenses,
  });

  @override
  State<BudgetSettingsScreen> createState() => _BudgetSettingsScreenState();
}

class _BudgetSettingsScreenState extends State<BudgetSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _limitController;
  final _categoryController = TextEditingController();
  final List<String> _categories = ['Food', 'Transport', 'Shopping', 'Utilities'];

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(text: widget.currentMonthlyLimit.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _limitController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final parsed = double.tryParse(_limitController.text.replaceAll(',', '')) ?? widget.currentMonthlyLimit;
    Navigator.pop(context, parsed);
  }

  void _addCategory() {
    if (_categoryController.text.isNotEmpty) {
      setState(() {
        _categories.add(_categoryController.text);
        _categoryController.clear();
      });
    }
  }

  void _removeCategory(int index) {
    setState(() {
      _categories.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget Settings'),
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
      ),
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BudgetProgressIndicator(
                  budgetLimit: double.tryParse(_limitController.text) ?? widget.currentMonthlyLimit,
                  totalExpenses: widget.totalExpenses,
                ),
                const SizedBox(height: 32),
                const Text('Monthly Budget Limit', style: TextStyle(color: Colors.white, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _limitController,
                  onChanged: (value) => setState(() {}), // Rebuild to update progress bar
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Limit (PKR)', floatingLabelBehavior: FloatingLabelBehavior.never),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter a limit';
                    if (double.tryParse(v.replaceAll(',', '')) == null) return 'Enter a valid number';
                    if (double.parse(v.replaceAll(',', '')) <= 0) return 'Limit must be positive';
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                const Text('Manage Categories', style: TextStyle(color: Colors.white, fontSize: 14)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _categoryController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(labelText: 'New Category'),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, color: Colors.white),
                      onPressed: _addCategory,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text(_categories[index], style: const TextStyle(color: Colors.white)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () => _removeCategory(index),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(onPressed: _save, child: const Text('Save')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BudgetProgressIndicator extends StatelessWidget {
  final double budgetLimit;
  final double totalExpenses;

  const BudgetProgressIndicator({
    super.key,
    required this.budgetLimit,
    required this.totalExpenses,
  });

  @override
  Widget build(BuildContext context) {
    final double progress = budgetLimit > 0 ? (totalExpenses / budgetLimit).clamp(0.0, 1.0) : 0.0;
    final double percentage = progress * 100;

    final Color progressColor;
    if (percentage > 90) {
      progressColor = Colors.redAccent;
    } else if (percentage > 60) {
      progressColor = Colors.orangeAccent;
    } else {
      progressColor = AppColors.primaryColor;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Budget Progress',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Spent: PKR ${totalExpenses.toStringAsFixed(0)}',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            Text(
              'Limit: PKR ${budgetLimit.toStringAsFixed(0)}',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 12,
            color: Colors.grey.shade800,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                width: (MediaQuery.of(context).size.width - 40) * progress,
                decoration: BoxDecoration(
                  color: progressColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (percentage > 90)
          const Text(
            "You've exceeded your budget.",
            style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
          ),
      ],
    );
  }
}
