import 'package:cloud_firestore/cloud_firestore.dart';

class AssetModel {
  final String id;
  final String type;
  final String name;
  final double price;
  final DateTime dateAdded;

  const AssetModel({
    required this.id,
    required this.type,
    required this.name,
    required this.price,
    required this.dateAdded,
  });

  AssetModel copyWith({
    String? id,
    String? type,
    String? name,
    double? price,
    DateTime? dateAdded,
  }) {
    return AssetModel(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      price: price ?? this.price,
      dateAdded: dateAdded ?? this.dateAdded,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'name': name,
      'price': price,
      'dateAdded': Timestamp.fromDate(dateAdded),
    };
  }

  factory AssetModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AssetModel(
      id: doc.id,
      type: data['type'] as String? ?? 'Other',
      name: data['name'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      dateAdded: (data['dateAdded'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
