
import 'task_model.dart';

enum ReminderType {
  customReminder,
  deadlineApproaching,
  overdue,
}

class ReminderPlan {
  final String id;
  final String taskId;
  final String taskTitle;
  final String categoryName;
  final DateTime scheduledAt;
  final ReminderType type;

  const ReminderPlan({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.categoryName,
    required this.scheduledAt,
    required this.type,
  });

  String get title {
    switch (type) {
      case ReminderType.customReminder:
        return 'Pengingat Tugas';

      case ReminderType.deadlineApproaching:
        return 'Deadline Mendekat';

      case ReminderType.overdue:
        return 'Tugas Terlambat';
    }
  }

  String get message {
    switch (type) {
      case ReminderType.customReminder:
        return 'Jangan lupa menyelesaikan $taskTitle '
            'untuk mata kuliah $categoryName.';

      case ReminderType.deadlineApproaching:
        return 'Deadline tugas $taskTitle sudah dekat. '
            'Segera selesaikan tugasmu.';

      case ReminderType.overdue:
        return 'Tugas $taskTitle telah melewati '
            'batas waktu pengumpulan.';
    }
  }
}

class ReminderService {
  static const Duration deadlineWarning =
      Duration(hours: 24);

  static const Duration overdueDelay =
      Duration(minutes: 1);

  // Membuat daftar jadwal reminder berdasarkan tugas.
  List<ReminderPlan> createReminderPlans(
    List<TaskModel> tasks, {
    DateTime? currentTime,
  }) {
    final now = currentTime ?? DateTime.now();

    final plans = <ReminderPlan>[];

    for (final task in tasks) {
      if (task.isCompleted) continue;

      // 1. Reminder sesuai waktu pilihan pengguna.
      if (task.reminderAt != null) {
        final reminderTime = task.reminderAt!;

        if (reminderTime.isBefore(task.deadline)) {
          plans.add(
            ReminderPlan(
              id: '${task.id}_custom',
              taskId: task.id,
              taskTitle: task.title,
              categoryName: task.categoryName,
              scheduledAt: reminderTime.isAfter(now)
                  ? reminderTime
                  : now.add(const Duration(seconds: 1)),
              type: ReminderType.customReminder,
            ),
          );
        }
      }

      // 2. Pengingat 24 jam sebelum deadline.
      final warningTime =
          task.deadline.subtract(deadlineWarning);

      if (task.deadline.isAfter(now)) {
        plans.add(
          ReminderPlan(
            id: '${task.id}_deadline',
            taskId: task.id,
            taskTitle: task.title,
            categoryName: task.categoryName,
            scheduledAt: warningTime.isAfter(now)
                ? warningTime
                : now.add(const Duration(seconds: 1)),
            type: ReminderType.deadlineApproaching,
          ),
        );
      }

      // 3. Pengingat jika tugas melewati deadline.
      final overdueTime =
          task.deadline.add(overdueDelay);

      if (overdueTime.isAfter(now)) {
        plans.add(
          ReminderPlan(
            id: '${task.id}_overdue',
            taskId: task.id,
            taskTitle: task.title,
            categoryName: task.categoryName,
            scheduledAt: overdueTime,
            type: ReminderType.overdue,
          ),
        );
      }
    }

    plans.sort(
      (a, b) => a.scheduledAt.compareTo(b.scheduledAt),
    );

    return plans;
  }

  // Mengambil reminder yang sudah waktunya diproses.
  List<ReminderPlan> getDueReminders(
    List<ReminderPlan> plans, {
    DateTime? currentTime,
  }) {
    final now = currentTime ?? DateTime.now();

    return plans.where(
      (plan) => !plan.scheduledAt.isAfter(now),
    ).toList();
  }

  // Mengambil reminder yang masih akan datang.
  List<ReminderPlan> getUpcomingReminders(
    List<ReminderPlan> plans, {
    DateTime? currentTime,
  }) {
    final now = currentTime ?? DateTime.now();

    return plans.where(
      (plan) => plan.scheduledAt.isAfter(now),
    ).toList();
  }

  // Menghitung jumlah tugas yang terlambat.
  int countOverdueTasks(List<TaskModel> tasks) {
    return tasks.where((task) => task.isOverdue).length;
  }

  // Menghitung jumlah tugas yang mendekati deadline.
  int countUpcomingTasks(List<TaskModel> tasks) {
    return tasks.where((task) => task.isDueSoon).length;
  }
}
