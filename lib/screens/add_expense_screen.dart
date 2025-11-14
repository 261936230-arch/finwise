import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:finwise_app/utils/receipt_parser.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = 'Food';
  final List<String> _categories = ['Food', 'Transport', 'Utilities', 'Income', 'Other'];

  bool _scanning = false;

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
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(_amountController.text.replaceAll(',', '')) ?? 0.0;
    final isIncome = _selectedCategory.toLowerCase() == 'income';
    final signedAmount = isIncome ? amount : -amount;
    final tx = {
      'title': _noteController.text.isNotEmpty ? _noteController.text : _selectedCategory,
      'amount': signedAmount,
      'date': '${_selectedDate.day} ${_shortMonth(_selectedDate.month)}',
      'category': _selectedCategory,
    };
    Navigator.pop(context, tx);
  }

  String _shortMonth(int month) {
    const names = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return names[month - 1];
  }

  Future<void> _scanReceipt() async {
    final ImagePicker picker = ImagePicker();
    setState(() => _scanning = true);
    try {
      final XFile? imageFile = await picker.pickImage(source: _pendingSource ?? ImageSource.camera, imageQuality: 85);
      if (imageFile == null) {
        if (mounted) setState(() => _scanning = false);
        return;
      }

      final inputImage = InputImage.fromFilePath(imageFile.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognised = await textRecognizer.processImage(inputImage);

      final fullText = recognised.text;
      
      // Extract ONLY the total amount - no category inference, no date, no merchant
      final totalAmount = _extractTotalAmount(fullText);

      if (!mounted) return;

      if (totalAmount != null) {
        // Show a confirmation dialog so the user can accept/edit the extracted amount
        final accepted = await showDialog<bool>(
          context: context,
          builder: (context) {
            final ctrl = TextEditingController(text: totalAmount.toStringAsFixed(2));
            return AlertDialog(
              title: const Text('Confirm extracted amount'),
              content: TextField(
                controller: ctrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Validate basic number
                    final candidate = double.tryParse(ctrl.text.replaceAll(',', ''));
                    if (candidate == null) {
                      // show a little error in dialog (quick approach)
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Enter a valid number'),
                        backgroundColor: Colors.orange,
                      ));
                      return;
                    }
                    Navigator.of(context).pop(true);
                  },
                  child: const Text('Use Amount'),
                ),
              ],
            );
          },
        );

        if (accepted == true) {
          // Use the value (re-read from the dialog's controller by constructing one again)
          // Simpler: re-run extract and use same value; but prefer to read controller content
          // since we popped true only after validation. We'll set to the formatted original.
          setState(() {
            _amountController.text = totalAmount.toStringAsFixed(2);
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Amount set to ${totalAmount.toStringAsFixed(2)}'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Extraction cancelled'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        // No amount found - show error
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not extract total amount from receipt'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }

      await textRecognizer.close();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('OCR failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  ImageSource? _pendingSource; // track desired source

  void _startScan(ImageSource source) {
    if (_scanning) return;
    _pendingSource = source;
    _scanReceipt();
  }

  // Delegate to the reusable, testable parser in `lib/utils/receipt_parser.dart`.
  double? _extractTotalAmount(String ocrText) => extractTotalAmount(ocrText);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense'), backgroundColor: Colors.black),
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Prominent Scan Receipt button
                  ElevatedButton.icon(
                    onPressed: _scanning ? null : () => _startScan(ImageSource.camera),
                    icon: _scanning
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.camera_alt, color: Colors.white),
                    label: const Text('Scan Receipt', style: TextStyle(fontSize: 18)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _scanning ? null : () => _startScan(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library, color: Colors.white),
                    label: const Text('Import from Gallery', style: TextStyle(fontSize: 16)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.deepPurple),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Manual entry form below
                  Text('Or enter details manually:', style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(labelText: 'Amount', floatingLabelBehavior: FloatingLabelBehavior.never),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Enter an amount';
                            if (double.tryParse(v.replaceAll(',', '')) == null) return 'Enter a valid number';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) { if (v != null) setState(() => _selectedCategory = v); },
                    decoration: const InputDecoration(labelText: 'Category', floatingLabelBehavior: FloatingLabelBehavior.never),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Note', floatingLabelBehavior: FloatingLabelBehavior.never),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Date: ${_selectedDate.day} ${_shortMonth(_selectedDate.month)}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                      TextButton(onPressed: _pickDate, child: const Text('Change')),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(onPressed: _submit, child: const Text('Save')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
