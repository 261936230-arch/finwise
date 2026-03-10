import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/expense_model.dart';
// ...existing code...
import '../services/analytics/analytics_service.dart';
import '../services/auth/auth_service.dart';
import '../services/firestore/firestore_service.dart';
import '../services/notifications/notification_service.dart';
// Storage removed: pure Firestore setup (no uploads)
import '../theme.dart';
import '../utils/receipt_parser.dart';

class AddExpenseScreen extends StatefulWidget {
  final void Function(Map<String, dynamic>)? onAdd;

  const AddExpenseScreen({super.key, this.onAdd});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = 'Food';
  String _selectedCurrency = 'PKR';
  final List<String> _categories = ['Food', 'Transport', 'Utilities', 'Other'];
  final List<String> _currencies = ['PKR', 'USD', 'EUR'];

  bool _scanning = false;
  // Only expense transactions allowed
  File? _lastReceiptFile;
  String? _receiptUrl;
  final _firestoreService = FirestoreService();
  // Storage removed
  final _analytics = AnalyticsService();
  final _authService = AuthService();
  final _notificationService = NotificationService();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primaryColor,
              onPrimary: Colors.black,
              surface: AppColors.surfaceColor,
              onSurface: Colors.white,
            ), dialogTheme: const DialogThemeData(backgroundColor: AppColors.surfaceColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(_amountController.text.replaceAll(',', '')) ?? 0.0;
    final tx = {
      'title': _noteController.text.isNotEmpty ? _noteController.text : _selectedCategory,
      'amount': -amount,
      'date': DateFormat('d MMM').format(_selectedDate),
      'category': _selectedCategory,
      'currency': _selectedCurrency,
    };

    final user = _authService.currentUser ?? FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to record transactions.')),
      );
      return;
    }

    try {
      final expense = ExpenseModel(
        id: '',
        amount: amount,
        category: _selectedCategory,
        note: _noteController.text,
        date: _selectedDate,
        location: '',
        currency: _selectedCurrency,
        receiptUrl: _receiptUrl ?? '',
      );
      final saved = await _firestoreService.addExpense(user.uid, expense);
      await _analytics.logExpenseAdded(amount: amount, category: _selectedCategory);
      await _notificationService.triggerExpensePush(saved.id);
      await _maybeAlertBudget(user.uid);

      if (widget.onAdd != null) {
        widget.onAdd!(tx);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense saved')));
        _formKey.currentState?.reset();
        _amountController.clear();
        _noteController.clear();
        setState(() {
          _selectedCategory = 'Food';
          _selectedDate = DateTime.now();
          _receiptUrl = null;
          _lastReceiptFile = null;
        });
      }
      // Removed: Only expense transactions allowed
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save: $e')),
      );
    }
  }

  Future<void> _scanReceipt({required ImageSource source}) async {
    final ImagePicker picker = ImagePicker();
    setState(() => _scanning = true);
    try {
      final XFile? imageFile = await picker.pickImage(source: source, imageQuality: 85);
      if (imageFile == null) {
        if (mounted) setState(() => _scanning = false);
        return;
      }

      _lastReceiptFile = File(imageFile.path);
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognised = await textRecognizer.processImage(inputImage);
      final totalAmount = extractTotalAmount(recognised.text);

      if (!mounted) return;

      if (totalAmount != null) {
        setState(() {
          _amountController.text = totalAmount.toStringAsFixed(2);
        });
        if (_lastReceiptFile != null) {
          await _uploadReceipt(_lastReceiptFile!);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Amount set to ${totalAmount.toStringAsFixed(2)}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not extract total amount from receipt')),
        );
      }
      await textRecognizer.close();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('OCR failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _uploadReceipt(File file) async {
    try {
      // Storage removed: skip receipt uploads
      await _analytics.logReceiptScanned();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Receipt upload failed: $e')),
      );
    }
  }

  Future<void> _maybeAlertBudget(String userId) async {
    try {
      final expenses = await _firestoreService.getExpenses(userId);
      final now = DateTime.now();
      final currentMonthExpenses = expenses
          .where((e) => e.date.year == now.year && e.date.month == now.month)
          .fold<double>(0, (sum, e) => sum + e.amount);
      final budget = await _firestoreService.getBudgetLimit(userId);
      if (budget.limit <= 0) return;
      final usage = (currentMonthExpenses / budget.limit) * 100;
      if (usage >= 90) {
        await _notificationService.showBudgetExceededReminder(usage);
      }
    } catch (_) {
      // Silent fail to avoid blocking UX.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Add Expense', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildAmountField(),
                const SizedBox(height: 16),
                _buildCategoryField(),
                const SizedBox(height: 16),
                _buildNoteField(),
                const SizedBox(height: 16),
                _buildDateField(),
                const SizedBox(height: 32),
                _buildScanButtonsRow(),
                const SizedBox(height: 16),
                _buildSubmitButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ...existing code...

  Widget _buildAmountField() {
    return TextFormField(
      controller: _amountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        hintText: '0.00',
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
        border: InputBorder.none,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: DropdownButton<String>(
            value: _selectedCurrency,
            onChanged: (value) {
              if (value != null) setState(() => _selectedCurrency = value);
            },
            items: _currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            dropdownColor: AppColors.surfaceColor,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            underline: Container(),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
          ),
        ),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Enter an amount';
        if (double.tryParse(v.replaceAll(',', '')) == null) return 'Enter a valid number';
        return null;
      },
    );
  }

  Widget _buildCategoryField() {
    return _buildTextField(
      child: DropdownButtonFormField<String>(
        initialValue: _selectedCategory,
        items: _categories.where((c) => c != 'Income').map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) {
          if (v != null) setState(() => _selectedCategory = v);
        },
        decoration: const InputDecoration(border: InputBorder.none),
        dropdownColor: AppColors.surfaceColor,
        icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
      label: 'Category',
      icon: Icons.category,
    );
  }

  Widget _buildNoteField() {
    return _buildTextField(
      child: TextFormField(
        controller: _noteController,
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: const InputDecoration(
          border: InputBorder.none,
          hintText: 'e.g. Coffee with friends',
          hintStyle: TextStyle(color: Colors.white54),
        ),
      ),
      label: 'Note',
      icon: Icons.description,
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: _pickDate,
      child: _buildTextField(
        child: Text(
          DateFormat('EEEE, d MMMM yyyy').format(_selectedDate),
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        label: 'Date',
        icon: Icons.calendar_today,
      ),
    );
  }

  Widget _buildTextField({required Widget child, required String label, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 20),
          const SizedBox(width: 16),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildScanButton() {
    return OutlinedButton.icon(
      onPressed: _scanning ? null : () => _scanReceipt(source: ImageSource.camera),
      icon: _scanning
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Icon(Icons.document_scanner_outlined, size: 20),
      label: const Text('Scan Receipt'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        side: const BorderSide(color: AppColors.surfaceColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildScanButtonsRow() {
    return Row(
      children: [
        Expanded(child: _buildScanButton()),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _scanning ? null : () => _scanReceipt(source: ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined, size: 20),
            label: const Text('From Gallery'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: AppColors.surfaceColor),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _submit,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryColor,
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Text('Add Transaction', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }
}
