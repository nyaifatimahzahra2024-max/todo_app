// lib/models/task_category.dart

import 'package:flutter/material.dart';

class TaskCategory {
  const TaskCategory({
    this.id,
    required this.name,
    required this.colorHex,
  });

  final int? id; // null sebelum disimpan
  final String name;
  final String colorHex; // contoh: '#3F51B5'

  Color get color =>
      Color(int.parse(colorHex.substring(1), radix: 16) | 0xFF000000);

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'color_hex': colorHex,
      };

  factory TaskCategory.fromMap(Map<String, dynamic> m) => TaskCategory(
        id: m['id'] as int,
        name: m['name'] as String,
        colorHex: m['color_hex'] as String,
      );
}
