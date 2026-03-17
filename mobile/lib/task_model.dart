import 'package:intl/intl.dart';

class Task {
  String id;
  String content;
  String module;
  String date; // yyyy-MM-dd
  String? time; // HH:mm
  String repeat;
  List<String> completedDates;
  DateTime createdAt;
  String? endDate; // yyyy-MM-dd，重复任务的逻辑结项日

  Task({
    required this.id,
    required this.content,
    required this.module,
    required this.date,
    this.time,
    required this.repeat,
    List<String>? completedDates,
    required this.createdAt,
    this.endDate,
  }) : completedDates = completedDates ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'content': content,
        'module': module,
        'date': date,
        'time': time,
        'repeat': repeat,
        'completedDates': completedDates,
        'createdAt': createdAt.toIso8601String(),
        'endDate': endDate,
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'],
        content: json['content'],
        module: json['module'],
        date: json['date'],
        time: json['time'],
        repeat: json['repeat'],
        completedDates: json['completedDates'] != null
            ? List<String>.from(json['completedDates'])
            : [],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateFormat('yyyy-MM-dd').parse(json['date']), // ✅ 兜底
        endDate: json['endDate'],
      );
}