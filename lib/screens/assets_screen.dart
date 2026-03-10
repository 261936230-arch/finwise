import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../services/firestore/firestore_service.dart';
import '../models/asset_model.dart';
import '../providers/current_user_provider.dart';

// Asset model class
// Using Firestore-backed AssetModel; local class removed

class AssetsScreen extends StatefulWidget {
  const AssetsScreen({super.key});

  @override
  State<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends State<AssetsScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<AssetModel> _assets = [];
  bool _isLoading = true;
  final _firestore = FirestoreService();
  final _auth = FirebaseAuth.instance;
  String? _uid;

  // Form fields
  String? _selectedType;
  final _assetNameController = TextEditingController();
  final _priceController = TextEditingController();

  // Asset categories
  final List<String> _assetTypes = [
    'Vehicles',
    'Properties',
    'Gold',
    'Stocks',
    'Crypto',
    'Cash',
    'Jewelry',
    'Business',
    'Other',
  ];

  // Asset type icons
  final Map<String, IconData> _typeIcons = {
    'Vehicles': Icons.directions_car,
    'Properties': Icons.home,
    'Gold': Icons.circle,
    'Stocks': Icons.show_chart,
    'Crypto': Icons.currency_bitcoin,
    'Cash': Icons.attach_money,
    'Jewelry': Icons.watch,
    'Business': Icons.business_center,
    'Other': Icons.category,
  };

  // Green accent color (matching the image)
  static const Color _greenAccent = Color(0xFF4CAF50);

  @override
  void initState() {
    super.initState();
    _initAuthAndLoad();
  }

  @override
  void dispose() {
    _assetNameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _initAuthAndLoad() async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }
    _uid = user.uid;
    _firestore.watchAssets(_uid!).listen((items) {
      setState(() {
        _assets
          ..clear()
          ..addAll(items);
        _isLoading = false;
      });
    });
  }

  // Firestore persistence handled per operation

  // Add or update asset
  Future<void> _saveAsset({int? editIndex}) async {
    if (_formKey.currentState!.validate()) {
      final price = double.tryParse(_priceController.text) ?? 0.0;
      final asset = AssetModel(
        id: editIndex != null ? _assets[editIndex].id : '',
        type: _selectedType!,
        name: _assetNameController.text,
        price: price,
        dateAdded: editIndex != null ? _assets[editIndex].dateAdded : DateTime.now(),
      );
      if (_uid != null) {
        if (editIndex != null) {
          await _firestore.updateAsset(_uid!, asset);
        } else {
          await _firestore.addAsset(_uid!, asset);
        }
      }
      _resetForm();
    }
  }

  // Delete asset
  Future<void> _deleteAsset(int index) async {
    if (_uid == null) return;
    final id = _assets[index].id;
    await _firestore.deleteAsset(_uid!, id);
  }

  // Edit asset
  void _editAsset(int index) {
    final asset = _assets[index];
    _selectedType = asset.type;
    _assetNameController.text = asset.name;
    _priceController.text = asset.price.toString();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Asset', style: TextStyle(color: _greenAccent, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(child: _buildForm(editIndex: index)),
        actions: [
          TextButton(
            child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
            onPressed: () {
              Navigator.of(ctx).pop();
              _resetForm();
            },
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _greenAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Save Changes'),
            onPressed: () async {
              await _saveAsset(editIndex: index);
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  // Reset form fields
  void _resetForm() {
    setState(() {
      _selectedType = null;
      _assetNameController.clear();
      _priceController.clear();
    });
  }

  // Calculate total asset value
  double get _totalValue =>
      _assets.fold(0.0, (sum, item) => sum + item.price);

  // Build asset form
  Widget _buildForm({int? editIndex}) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedType,
            decoration: _inputDecoration('Asset Type'),
            dropdownColor: const Color(0xFF2A2A2A),
            style: const TextStyle(color: Colors.white),
            items: _assetTypes
                .map((type) => DropdownMenuItem(
                      value: type,
                      child: Text(type),
                    ))
                .toList(),
            onChanged: (val) => setState(() => _selectedType = val),
            validator: (val) =>
                val == null ? 'Select asset type' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _assetNameController,
            decoration: _inputDecoration('Asset Name'),
            style: const TextStyle(color: Colors.white),
            validator: (val) =>
                val == null || val.trim().isEmpty ? 'Enter asset name' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _priceController,
            decoration: _inputDecoration('Value'),
            style: const TextStyle(color: Colors.white),
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Enter price';
              final price = double.tryParse(val);
              if (price == null || price < 0) return 'Enter valid price';
              return null;
            },
          ),
          if (editIndex == null) const SizedBox(height: 20),
          if (editIndex == null)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _greenAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () async {
                  await _saveAsset();
                },
                child: const Text('Add Asset', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
        ],
      ),
    );
  }

  // Input decoration matching the image style
  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[500]),
      hintStyle: TextStyle(color: Colors.grey[600]),
      filled: true,
      fillColor: const Color(0xFF2A2A2A),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[700]!, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _greenAccent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
      ),
    );
  }

  // Build asset card matching the image design
  Widget _buildAssetCard(AssetModel asset, int index) {
    final icon = _typeIcons[asset.type] ?? Icons.category;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(16),
        border: const Border(
          left: BorderSide(color: _greenAccent, width: 4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _greenAccent, size: 32),
            ),
            const SizedBox(width: 16),
            // Asset info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    asset.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Builder(
                    builder: (context) {
                      final provider = context.watch<CurrentUserProvider>();
                      final currency = provider.user?.currency ?? 'PKR';
                      return Text(
                        '$currency ${NumberFormat('#,###').format(asset.price)}',
                        style: const TextStyle(
                          color: _greenAccent,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // Action buttons
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(8),
              ),
              child: IconButton(
                icon: const Icon(Icons.edit, color: _greenAccent, size: 20),
                onPressed: () => _editAsset(index),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(8),
              ),
              child: IconButton(
                icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: const Color(0xFF1E1E1E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      title: const Text('Delete Asset', style: TextStyle(color: Colors.white)),
                      content: Text('Are you sure you want to delete this asset?', style: TextStyle(color: Colors.grey[400])),
                      actions: [
                        TextButton(
                          child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
                          onPressed: () => Navigator.of(ctx).pop(false),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Delete'),
                          onPressed: () => Navigator.of(ctx).pop(true),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await _deleteAsset(index);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A1A1A),
        body: Center(child: CircularProgressIndicator(color: _greenAccent)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        title: const Text(
          'Assets',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Total Portfolio Value Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey[800]!, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Portfolio Value',
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final provider = context.watch<CurrentUserProvider>();
                        final currency = provider.user?.currency ?? 'PKR';
                        return Text(
                          '$currency ${NumberFormat('#,###.00').format(_totalValue)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 36,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Add New Asset Section
              const Text(
                'Add New Asset',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _buildForm(),
              const SizedBox(height: 24),
              // Your Assets Section
              const Text(
                'Your Assets',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _assets.isEmpty
                  ? Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      alignment: Alignment.center,
                      child: Text(
                        'No assets added yet',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 16,
                        ),
                      ),
                    )
                  : Column(
                      children: _assets
                          .asMap()
                          .entries
                          .map((entry) => _buildAssetCard(entry.value, entry.key))
                          .toList(),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
