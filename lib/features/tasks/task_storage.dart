
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'task_model.dart';

class TaskStorage {
  static const String _tasksKey = 'tuntasin_tasks';
  static const String _categoriesKey = 'tuntasin_categories';

  Future<void> saveTasks(List<TaskModel> tasks) async {
    final prefs = await SharedPreferences.getInstance();

    final data = tasks.map((task) => task.toMap()).toList();

    await prefs.setString(_tasksKey, jsonEncode(data));
  }

  Future<List<TaskModel>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_tasksKey);

    if (raw == null || raw.isEmpty) return [];

    final List<dynamic> decoded = jsonDecode(raw);

    return decoded.map((item) {
      return TaskModel.fromMap(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<void> upsertTask(TaskModel task) async {
    final tasks = await loadTasks();

    final index = tasks.indexWhere((t) => t.id == task.id);

    if (index == -1) {
      tasks.add(task);
    } else {
      tasks[index] = task;
    }

    await saveTasks(tasks);
  }

  Future<void> deleteTask(String id) async {
    final tasks = await loadTasks();
    tasks.removeWhere((task) => task.id == id);
    await saveTasks(tasks);
  }

  Future<void> updateTaskStatus(
    String id,
    bool isCompleted,
  ) async {
    final tasks = await loadTasks();

    final index = tasks.indexWhere((t) => t.id == id);

    if (index == -1) return;

    tasks[index] = tasks[index].copyWith(
      isCompleted: isCompleted,
    );

    await saveTasks(tasks);
  }

  Future<void> saveCategories(
    List<Map<String, String>> categories,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _categoriesKey,
      jsonEncode(categories),
    );
  }

  Future<List<Map<String, String>>> loadCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_categoriesKey);

    if (raw == null || raw.isEmpty) return [];

    final List<dynamic> decoded = jsonDecode(raw);

    return decoded.map((item) {
      final data = Map<String, dynamic>.from(item as Map);

      return {
        'id': data['id'] as String,
        'name': data['name'] as String,
      };
    }).toList();
  }

  Future<void> addCategory({
    required String id,
    required String name,
  }) async {
    final categories = await loadCategories();

    final exists = categories.any(
      (category) =>
          category['name']!.toLowerCase() ==
          name.toLowerCase(),
    );

    if (exists) {
      throw StateError('Kategori sudah tersedia.');
    }

    categories.add({
      'id': id,
      'name': name,
    });

    await saveCategories(categories);
  }

  Future<void> updateCategory({
    required String id,
    required String name,
  }) async {
    final categories = await loadCategories();

    final index = categories.indexWhere(
      (category) => category['id'] == id,
    );

    if (index == -1) {
      throw StateError('Kategori tidak ditemukan.');
    }

    final duplicate = categories.any(
      (category) =>
          category['id'] != id &&
          category['name']!.toLowerCase() ==
              name.toLowerCase(),
    );

    if (duplicate) {
      throw StateError('Nama kategori sudah digunakan.');
    }

    categories[index] = {
      'id': id,
      'name': name,
    };

    await saveCategories(categories);
  }

  Future<void> deleteCategory(String id) async {
    final categories = await loadCategories();

    categories.removeWhere(
      (category) => category['id'] == id,
    );

    await saveCategories(categories);
  }
}
