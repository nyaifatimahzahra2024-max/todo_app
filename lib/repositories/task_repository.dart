// lib/repositories/task_repository.dart

import '../db/database_helper.dart';
import '../models/task.dart';

enum TaskSort { dueDate, priority, createdAt }

class TaskSummary {
  const TaskSummary({
    required this.total,
    required this.selesai,
    required this.terlambat,
  });

  final int total;
  final int selesai;
  final int terlambat;
  int get belum => total - selesai;
}

class TaskRepository {
  final _dbHelper = DatabaseHelper.instance;
  static const _table = 'tasks';

  Future<int> insertTask(Task task) async {
    final db = await _dbHelper.database;
    return db.insert(_table, task.toMap());
  }

  /// Filter, pencarian, dan sort dalam satu query.
  Future<List<Task>> getTasks({
    int? categoryId,
    Priority? priority,
    bool? completed,
    String keyword = '',
    TaskSort sort = TaskSort.dueDate,
  }) async {
    final db = await _dbHelper.database;
    final where = <String>[];
    final args = <Object>[];

    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    if (priority != null) {
      where.add('priority = ?');
      args.add(priority.index);
    }
    if (completed != null) {
      where.add('is_completed = ?');
      args.add(completed ? 1 : 0);
    }

    final q = keyword.trim();
    if (q.isNotEmpty) {
      where.add('(title LIKE ? OR description LIKE ?)');
      args.addAll(['%$q%', '%$q%']);
    }

    final orderBy = switch (sort) {
      // tugas tanpa tenggat diletakkan paling akhir
      TaskSort.dueDate => 'due_date IS NULL, due_date ASC',
      TaskSort.priority => 'priority DESC, due_date ASC',
      TaskSort.createdAt => 'created_at DESC',
    };

    final rows = await db.query(
      _table,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: orderBy,
    );
    return rows.map(Task.fromMap).toList();
  }

  // Method sesuai Latihan 8.2 butir 3
  Future<List<Task>> getAllTasks() => getTasks();
  Future<List<Task>> getTasksByCategory(int id) => getTasks(categoryId: id);
  Future<List<Task>> getTasksByPriority(Priority p) => getTasks(priority: p);
  Future<List<Task>> searchTasks(String q) => getTasks(keyword: q);

  Future<int> updateTask(Task task) async {
    final db = await _dbHelper.database;
    return db.update(
      _table,
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> toggleComplete(Task task) async {
    final db = await _dbHelper.database;
    await db.update(
      _table,
      {'is_completed': task.isCompleted ? 0 : 1},
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<int> deleteTask(int id) async {
    final db = await _dbHelper.database;
    return db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  /// Ringkasan untuk dashboard (butir 8).
  Future<TaskSummary> getSummary() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT
        COUNT(*) AS total,
        COALESCE(SUM(is_completed), 0) AS selesai,
        COALESCE(SUM(CASE WHEN is_completed = 0
            AND due_date < date('now', 'localtime')
            THEN 1 ELSE 0 END), 0) AS terlambat
      FROM tasks''');
    final r = rows.first;
    return TaskSummary(
      total: r['total'] as int,
      selesai: r['selesai'] as int,
      terlambat: r['terlambat'] as int,
    );
  }

  /// Total dan jumlah selesai per kategori (LEFT JOIN).
  Future<List>> getSummaryPerCategory() async {
    final db = await _dbHelper.database;
    return db.rawQuery('''
      SELECT c.name, c.color_hex,
        COUNT(t.id) AS total,
        COALESCE(SUM(t.is_completed), 0) AS selesai
      FROM categories c
      LEFT JOIN tasks t ON t.category_id = c.id
      GROUP BY c.id
      ORDER BY c.name''');
  }
}
