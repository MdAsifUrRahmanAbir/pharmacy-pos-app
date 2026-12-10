import '../../core/constants/payment_method.dart';
import '../../core/utils/map_parsers.dart';

class ExpenseModel {
  final String id;
  final String title;
  final String category;
  final double amount;
  final String note;
  final PaymentMethod paymentMethod;
  final DateTime date;
  final DateTime createdAt;

  const ExpenseModel({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.note,
    required this.paymentMethod,
    required this.date,
    required this.createdAt,
  });

  factory ExpenseModel.fromMap(Map<String, dynamic> map) => ExpenseModel(
        id: parseString(map['id']),
        title: parseString(map['title']),
        category: parseString(map['category'], fallback: 'Other'),
        amount: parseDouble(map['amount']),
        note: parseString(map['note']),
        paymentMethod: PaymentMethod.fromKey(map['paymentMethod'] as String?),
        date: parseDate(map['date']),
        createdAt: parseDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'category': category,
        'amount': amount,
        'note': note.trim(),
        'paymentMethod': paymentMethod.key,
        'date': toTimestamp(date),
        'createdAt': toTimestamp(createdAt),
      };
}
