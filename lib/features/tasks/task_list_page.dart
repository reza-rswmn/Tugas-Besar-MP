import 'package:flutter/foundation.dart';

import 'reminder_service.dart';
import 'notification_service.dart';
import 'package:flutter/material.dart';
import 'task_model.dart';
import 'task_form_page.dart';
import 'task_storage.dart';

class TaskListPage extends StatefulWidget {
  final List<TaskCategoryOption> categories;
  final List<TaskModel> initialTasks;

  const TaskListPage({
    super.key,
    required this.categories,
    this.initialTasks = const [],
  });

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final TaskStorage _storage = TaskStorage();

final ReminderService _reminderService = ReminderService();

bool _notificationsReady = false;
  final List<TaskModel> _tasks = [];

  bool _isLoading = true;

  String? _selectedCategory;
  TaskPriority? _selectedPriority;
  int _statusFilter = 0;

  static const Color background = Color(0xFF100D1C);
  static const Color cardColor = Color(0xFF211A38);
  static const Color primaryColor = Color(0xFF8B5CF6);

  @override
void initState() {
  super.initState();

  _loadTasks();
  _initializeNotifications();
}

  Future<void> _loadTasks() async {
    try {
      final savedTasks = await _storage.loadTasks();

      if (!mounted) return;

      if (savedTasks.isEmpty && widget.initialTasks.isNotEmpty) {
        await _storage.saveTasks(widget.initialTasks);
        savedTasks.addAll(widget.initialTasks);
      }

      if (!mounted) return;

      setState(() {
        _tasks
          ..clear()
          ..addAll(savedTasks);

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Gagal memuat tugas: $e');
    }
  }

  // Inisialisasi sistem notifikasi.
  Future<void> _initializeNotifications() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
         defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    try {
      await NotificationService.instance.initialize();

      final granted =
          await NotificationService.instance.requestPermission();

      if (!granted || !mounted) return;

      _notificationsReady = true;

      final savedTasks = await _storage.loadTasks();

      for (final task in savedTasks) {
        await _syncTaskReminder(task);
      }
    } catch (e) {
      debugPrint('Gagal mengaktifkan notifikasi: $e');
    }
  }

  // Sinkronisasi jadwal pengingat setiap tugas berubah.
  Future<void> _syncTaskReminder(TaskModel task) async {
    if (!_notificationsReady) return;

    try {
      await NotificationService.instance
          .cancelTaskReminders(task.id);

      if (task.isCompleted) return;

      final plans = _reminderService.createReminderPlans(
        [task],
      );

      await NotificationService.instance.schedulePlans(plans);
    } catch (e) {
      debugPrint('Gagal mengatur reminder: $e');
    }
  }

  List<TaskModel> get _filteredTasks {
    final result = _tasks.where((task) {
      final categoryMatch = _selectedCategory == null ||
          task.categoryId == _selectedCategory;

      final priorityMatch = _selectedPriority == null ||
          task.priority == _selectedPriority;

      final statusMatch = _statusFilter == 0 ||
          (_statusFilter == 1 && !task.isCompleted) ||
          (_statusFilter == 2 && task.isCompleted);

      return categoryMatch && priorityMatch && statusMatch;
    }).toList();

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }

      return a.deadline.compareTo(b.deadline);
    });

    return result;
  }

  int get _activeCount =>
      _tasks.where((task) => !task.isCompleted).length;

  int get _completedCount =>
      _tasks.where((task) => task.isCompleted).length;

  int get _overdueCount =>
      _tasks.where((task) => task.isOverdue).length;

  int get _dueSoonCount =>
      _tasks.where((task) => task.isDueSoon).length;

  // TAMBAH DAN EDIT TUGAS
  Future<void> _openTaskForm({TaskModel? task}) async {
    if (widget.categories.isEmpty) {
      _showMessage(
        'Tambahkan kategori mata kuliah terlebih dahulu.',
      );
      return;
    }

    final result = await Navigator.push<TaskModel>(
      context,
      MaterialPageRoute(
        builder: (context) => TaskFormPage(
          categories: widget.categories,
          initialTask: task,
        ),
      ),
    );

    if (result == null || !mounted) return;

    try {
      await _storage.upsertTask(result);
      await _syncTaskReminder(result);
      if (!mounted) return;

      setState(() {
        final index = _tasks.indexWhere(
          (item) => item.id == result.id,
        );

        if (index == -1) {
          _tasks.add(result);
        } else {
          _tasks[index] = result;
        }
      });

      _showMessage(
        task == null
            ? 'Tugas berhasil ditambahkan.'
            : 'Tugas berhasil diperbarui.',
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan tugas: $e');
    }
  }

  // MENGUBAH STATUS TUGAS
  Future<void> _toggleCompleted(TaskModel task) async {
    final updatedTask = task.copyWith(
      isCompleted: !task.isCompleted,
    );

    try {
      await _storage.upsertTask(updatedTask);
      await _syncTaskReminder(updatedTask);
      if (!mounted) return;

      setState(() {
        final index = _tasks.indexWhere(
          (item) => item.id == task.id,
        );

        if (index != -1) {
          _tasks[index] = updatedTask;
        }
      });

      _showMessage(
        updatedTask.isCompleted
            ? 'Selamat! Tugas berhasil diselesaikan.'
            : 'Tugas dikembalikan ke daftar aktif.',
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui tugas: $e');
    }
  }

  // MENGHAPUS TUGAS
  Future<void> _deleteTask(TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Hapus Tugas?',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Apakah kamu yakin ingin menghapus "${task.title}"?',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Batal',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      try {
        await _storage.deleteTask(task.id);
        if (_notificationsReady) {
  try {
    await NotificationService.instance
        .cancelTaskReminders(task.id);
  } catch (e) {
    debugPrint('Gagal membatalkan reminder: $e');
  }
}
        if (!mounted) return;

        setState(() {
          _tasks.removeWhere(
            (item) => item.id == task.id,
          );
        });

        _showMessage('Tugas berhasil dihapus.');
      } catch (e) {
        if (!mounted) return;
        _showMessage('Gagal menghapus tugas: $e');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF6D28D9),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatDeadline(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year} '
        '• ${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return const Color(0xFF22C55E);
      case TaskPriority.medium:
        return const Color(0xFFF59E0B);
      case TaskPriority.high:
        return const Color(0xFFEF4444);
    }
  }

  // KARTU RINGKASAN
  Widget _buildSummaryCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 12),
            Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // FILTER STATUS
  Widget _buildStatusFilter() {
    final options = [
      'Semua',
      'Belum selesai',
      'Selesai',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(options.length, (index) {
          final selected = _statusFilter == index;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(options[index]),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _statusFilter = index;
                });
              },
              selectedColor: primaryColor,
              backgroundColor: cardColor,
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontSize: 12,
              ),
              side: BorderSide.none,
            ),
          );
        }),
      ),
    );
  }

  // FILTER KATEGORI
  Widget _buildCategoryFilter() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: 'Semua kategori',
            selected: _selectedCategory == null,
            onTap: () {
              setState(() {
                _selectedCategory = null;
              });
            },
          ),
          ...widget.categories.map((category) {
            return _buildFilterChip(
              label: category.name,
              selected: _selectedCategory == category.id,
              onTap: () {
                setState(() {
                  _selectedCategory = category.id;
                });
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: const Color(0xFF6D28D9),
        backgroundColor: cardColor,
        labelStyle: TextStyle(
          color: selected ? Colors.white : Colors.white70,
          fontSize: 11,
        ),
        side: BorderSide.none,
      ),
    );
  }

  // FILTER PRIORITAS
  Widget _buildPriorityFilter() {
    return Wrap(
      spacing: 8,
      children: [
        _buildPriorityChip('Semua', null),
        _buildPriorityChip('Rendah', TaskPriority.low),
        _buildPriorityChip('Sedang', TaskPriority.medium),
        _buildPriorityChip('Tinggi', TaskPriority.high),
      ],
    );
  }

  Widget _buildPriorityChip(
    String label,
    TaskPriority? priority,
  ) {
    final selected = _selectedPriority == priority;

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _selectedPriority = priority;
        });
      },
      selectedColor: primaryColor.withOpacity(0.35),
      backgroundColor: cardColor,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white70,
        fontSize: 11,
      ),
      side: BorderSide.none,
    );
  }

  // KARTU TUGAS
  Widget _buildTaskCard(TaskModel task) {
    final priorityColor = _priorityColor(task.priority);

    final statusText = task.isCompleted
        ? 'Selesai'
        : task.isOverdue
            ? 'Terlambat'
            : task.isDueSoon
                ? 'Mendekati deadline'
                : 'Belum selesai';

    final statusColor = task.isCompleted
        ? const Color(0xFF22C55E)
        : task.isOverdue
            ? const Color(0xFFEF4444)
            : task.isDueSoon
                ? const Color(0xFFF59E0B)
                : Colors.white54;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: task.isOverdue && !task.isCompleted
              ? Colors.redAccent.withOpacity(0.45)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  task.categoryName,
                  style: const TextStyle(
                    color: Color(0xFFA78BFA),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                color: cardColor,
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.white60,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _openTaskForm(task: task);
                  } else if (value == 'delete') {
                    _deleteTask(task);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text(
                      'Edit tugas',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Hapus tugas',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    color: task.isCompleted
                        ? Colors.white54
                        : Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
              ),
              Checkbox(
                value: task.isCompleted,
                activeColor: const Color(0xFF22C55E),
                onChanged: (_) => _toggleCompleted(task),
              ),
            ],
          ),
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              task.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 7,
            children: [
              _buildTag(
                task.priority.label,
                priorityColor,
                Icons.flag_rounded,
              ),
              _buildTag(
                statusText,
                statusColor,
                task.isCompleted
                    ? Icons.check_circle
                    : task.isOverdue
                        ? Icons.warning_rounded
                        : Icons.access_time_rounded,
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                color: Colors.white54,
                size: 15,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _formatDeadline(task.deadline),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ),
              if (task.reminderAt != null)
                const Icon(
                  Icons.notifications_active_outlined,
                  color: Color(0xFF22C55E),
                  size: 17,
                ),
            ],
          ),
        ],
      ),
    );
  }

  // LABEL STATUS DAN PRIORITAS
  Widget _buildTag(
    String label,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // TAMPILAN KETIKA BELUM ADA TUGAS
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.assignment_outlined,
            size: 65,
            color: Colors.white24,
          ),
          const SizedBox(height: 15),
          const Text(
            'Belum Ada Tugas',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Tambahkan tugas pertamamu sekarang.',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => _openTaskForm(),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Tugas'),
            style: FilledButton.styleFrom(
              backgroundColor: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  // HALAMAN UTAMA DAFTAR TUGAS
  @override
  Widget build(BuildContext context) {
    final tasks = _filteredTasks;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF17122A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Daftar Tugas',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _selectedCategory = null;
                _selectedPriority = null;
                _statusFilter = 0;
              });
            },
            tooltip: 'Reset filter',
            icon: const Icon(Icons.filter_alt_off_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTaskForm(),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Tugas'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: primaryColor,
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(18),
                      children: [
                        Row(
                          children: [
                            _buildSummaryCard(
                              title: 'Aktif',
                              count: _activeCount,
                              icon: Icons.assignment_outlined,
                              color: const Color(0xFF8B5CF6),
                            ),
                            const SizedBox(width: 10),
                            _buildSummaryCard(
                              title: 'Mendekati deadline',
                              count: _dueSoonCount,
                              icon: Icons.access_time,
                              color: const Color(0xFFF59E0B),
                            ),
                            const SizedBox(width: 10),
                            _buildSummaryCard(
                              title: 'Terlambat',
                              count: _overdueCount,
                              icon: Icons.warning_amber_rounded,
                              color: const Color(0xFFEF4444),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                color: Color(0xFF22C55E),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Tugas yang sudah selesai',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Text(
                                '$_completedCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Status Tugas',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildStatusFilter(),
                        const SizedBox(height: 20),
                        const Text(
                          'Kategori Mata Kuliah',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildCategoryFilter(),
                        const SizedBox(height: 20),
                        const Text(
                          'Prioritas',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildPriorityFilter(),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Daftar Tugas Saya',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              '${tasks.length} tugas',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (tasks.isEmpty)
                          SizedBox(
                            height: 240,
                            child: _buildEmptyState(),
                          )
                        else
                          ...tasks.map(
                            (task) => Padding(
                              padding: const EdgeInsets.only(bottom: 13),
                              child: _buildTaskCard(task),
                            ),
                          ),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
