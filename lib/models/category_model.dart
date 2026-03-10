import 'package:flutter/material.dart';

/// Represents a spending category (e.g., Food, Transport).
class CategoryModel {
  final String id;
  final String name;
  final String icon; // material icon name, e.g. "shopping_bag"
  final Color color;
  final bool isDefault;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.isDefault = false,
  });

  CategoryModel copyWith({
    String? id,
    String? name,
    String? icon,
    Color? color,
    bool? isDefault,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json, {String? id}) {
    return CategoryModel(
      id: id ?? (json['id'] as String? ?? ''),
      name: (json['name'] as String? ?? '').trim(),
      icon: (json['icon'] as String? ?? 'category').trim(),
      color: Color((json['color'] as int?) ?? Colors.grey.value),
      isDefault: (json['isDefault'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'icon': icon,
      'color': color.value,
      'isDefault': isDefault,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryModel &&
        other.id == id &&
        other.name == name &&
        other.icon == icon &&
        other.color.value == color.value &&
        other.isDefault == isDefault;
  }

  @override
  int get hashCode => Object.hash(id, name, icon, color.value, isDefault);

  static List<CategoryModel> defaultCategories = const [
    CategoryModel(id: 'food', name: 'Food', icon: 'restaurant', color: Color(0xFF00FF7F), isDefault: true),
    CategoryModel(id: 'transport', name: 'Transport', icon: 'directions_car', color: Color(0xFF00E5FF), isDefault: true),
    CategoryModel(id: 'shopping', name: 'Shopping', icon: 'shopping_bag', color: Color(0xFFFF8C42), isDefault: true),
    CategoryModel(id: 'bills', name: 'Bills', icon: 'receipt_long', color: Color(0xFF9B59B6), isDefault: true),
    CategoryModel(id: 'health', name: 'Health', icon: 'local_hospital', color: Color(0xFFFF4FA7), isDefault: true),
    CategoryModel(id: 'groceries', name: 'Groceries', icon: 'local_grocery_store', color: Color(0xFF39FF14), isDefault: true),
    CategoryModel(id: 'misc', name: 'Misc', icon: 'category', color: Color(0xFFFFD700), isDefault: true),
  ];
}
