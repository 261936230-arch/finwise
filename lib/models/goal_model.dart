import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class GoalModel extends Equatable {
  final String id;
  final String title;
  final double targetAmount;
  final double currentAmount;

  const GoalModel({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
    };
  }

  factory GoalModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return GoalModel(
      id: doc.id,
      title: data['title'] as String? ?? 'Goal',
      targetAmount: (data['targetAmount'] as num?)?.toDouble() ?? 0,
      currentAmount: (data['currentAmount'] as num?)?.toDouble() ?? 0,
    );
  }

  GoalModel copyWith({String? id, String? title, double? targetAmount, double? currentAmount}) {
    return GoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
    );
  }

  @override
  List<Object?> get props => [id, title, targetAmount, currentAmount];
}
