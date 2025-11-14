import 'package:flutter/material.dart';

class BudgetSettingsScreen extends StatefulWidget {
  final double currentMonthlyLimit;
  const BudgetSettingsScreen({super.key, required this.currentMonthlyLimit});

  @override
  State<BudgetSettingsScreen> createState() => _BudgetSettingsScreenState();
}

class _BudgetSettingsScreenState extends State<BudgetSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _limitController;

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(text: widget.currentMonthlyLimit.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final parsed = double.tryParse(_limitController.text.replaceAll(',', '')) ?? widget.currentMonthlyLimit;
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Budget Settings'), backgroundColor: Colors.black),
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Monthly Budget Limit', style: TextStyle(color: Colors.white, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _limitController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Limit (PKR)', floatingLabelBehavior: FloatingLabelBehavior.never),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter a limit';
                    if (double.tryParse(v.replaceAll(',', '')) == null) return 'Enter a valid number';
                    return null;
                  },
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
