
enum TaskPriority {
  low,
  medium,
  high,
}

extension TaskPriorityExtension on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Rendah';
      case TaskPriority.medium:
        return 'Sedang';
      case TaskPriority.high:
        return 'Tinggi';
    }
  }
}

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String categoryId;
  final String categoryName;
  final TaskPriority priority;
  final DateTime deadline;
  final DateTime? reminderAt;
  final bool isCompleted;
  final DateTime createdAt;

  const TaskModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.categoryId,
    required this.categoryName,
    required this.priority,
    required this.deadline,
    this.reminderAt,
    this.isCompleted = false,
    required this.createdAt,
  });

  // Memeriksa apakah tugas sudah terlambat.
  bool get isOverdue {
    return !isCompleted && deadline.isBefore(DateTime.now());
  }

  // Memeriksa apakah deadline kurang dari 24 jam lagi.
  bool get isDueSoon {
    final difference = deadline.difference(DateTime.now());

    return !isCompleted &&
        !isOverdue &&
        difference <= const Duration(hours: 24);
  }

  // Mengubah data tugas.
  TaskModel copyWith({
    String? title,
    String? description,
    String? categoryId,
    String? categoryName,
    TaskPriority? priority,
    DateTime? deadline,
    DateTime? reminderAt,
    bool clearReminder = false,
    bool? isCompleted,
  }) {
    return TaskModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      priority: priority ?? this.priority,
      deadline: deadline ?? this.deadline,
      reminderAt:
          clearReminder ? null : (reminderAt ?? this.reminderAt),
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
    );
  }

  // Mengubah data menjadi Map untuk penyimpanan.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'priority': priority.name,
      'deadline': deadline.toIso8601String(),
      'reminderAt': reminderAt?.toIso8601String(),
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  // Membaca data dari Map.
  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      categoryId: map['categoryId'] as String,
      categoryName: map['categoryName'] as String,
      priority: TaskPriority.values.firstWhere(
        (item) => item.name == map['priority'],
        orElse: () => TaskPriority.medium,
      ),
      deadline: DateTime.parse(map['deadline'] as String),
      reminderAt: map['reminderAt'] == null
          ? null
          : DateTime.parse(map['reminderAt'] as String),
      isCompleted: map['isCompleted'] as bool? ?? false,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
