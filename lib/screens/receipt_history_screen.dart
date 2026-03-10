import 'package:flutter/material.dart';

class Receipt {
  final String id;
  final String storeName;
  final double totalAmount;
  final DateTime date;
  final String category;

  Receipt({
    required this.id,
    required this.storeName,
    required this.totalAmount,
    required this.date,
    required this.category,
  });
}

class ReceiptHistoryScreen extends StatelessWidget {
  final List<Receipt> receipts = [
    Receipt(id: '1', storeName: 'Khaadi', totalAmount: 3500.0, date: DateTime.now().subtract(const Duration(days: 1)), category: 'Shopping'),
    Receipt(id: '2', storeName: 'Carrefour', totalAmount: 7800.0, date: DateTime.now().subtract(const Duration(days: 3)), category: 'Groceries'),
    Receipt(id: '3', storeName: 'Shell', totalAmount: 2500.0, date: DateTime.now().subtract(const Duration(days: 5)), category: 'Transport'),
  ];

  ReceiptHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt History'),
        backgroundColor: Colors.blue.shade800,
      ),
      body: ListView.builder(
        itemCount: receipts.length,
        itemBuilder: (context, index) {
          final receipt = receipts[index];
          return ListTile(
            title: Text(receipt.storeName),
            subtitle: Text('${receipt.category} - ${receipt.date.toLocal().toString().split(' ')[0]}'),
            trailing: Text('PKR ${receipt.totalAmount.toStringAsFixed(2)}'),
            onTap: () {
              // Navigate to receipt detail screen
            },
          );
        },
      ),
    );
  }
}
