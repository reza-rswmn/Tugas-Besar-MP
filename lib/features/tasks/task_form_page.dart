
import 'package:flutter/material.dart';
import 'task_model.dart';

class TaskCategoryOption {
  final String id;
  final String name;

  const TaskCategoryOption({
    required this.id,
    required this.name,
  });
}

class TaskFormPage extends StatefulWidget {
  final List<TaskCategoryOption> categories;
  final TaskModel? initialTask;

  const TaskFormPage({
    super.key,
    required this.categories,
    this.initialTask,
  });

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  TaskCategoryOption? _selectedCategory;
  TaskPriority _priority = TaskPriority.medium;

  late DateTime _deadline;
  DateTime? _reminderAt;

  static const Color background = Color(0xFF100D1C);
  static const Color cardColor = Color(0xFF211A38);
  static const Color primaryColor = Color(0xFF8B5CF6);

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();

    final task = widget.initialTask;

    _titleController = TextEditingController(
      text: task?.title ?? '',
    );

    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );

    _selectedCategory = widget.categories.cast<TaskCategoryOption?>().firstWhere(
      (category) => category?.id == task?.categoryId,
      orElse: () => widget.categories.isNotEmpty
          ? widget.categories.first
          : null,
    );

    _priority = task?.priority ?? TaskPriority.medium;
    _deadline = task?.deadline ??
        DateTime.now().add(const Duration(days: 1));

    _reminderAt = task?.reminderAt;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: primaryColor,
              surface: cardColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: primaryColor,
              surface: cardColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (time == null) return null;

    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _chooseDeadline() async {
    final result = await _pickDateTime(_deadline);

    if (result != null) {
      setState(() {
        _deadline = result;
      });
    }
  }

  Future<void> _chooseReminder() async {
    final result = await _pickDateTime(
      _reminderAt ?? _deadline.subtract(const Duration(hours: 1)),
    );

    if (result != null) {
      setState(() {
        _reminderAt = result;
      });
    }
  }

  void _saveTask() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan tambahkan kategori mata kuliah dahulu.'),
        ),
      );
      return;
    }

    if (_reminderAt != null &&
        !_reminderAt!.isBefore(_deadline)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waktu reminder harus sebelum deadline.'),
        ),
      );
      return;
    }

    if (_reminderAt != null &&
        !_reminderAt!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waktu reminder harus berada di masa depan.'),
        ),
      );
      return;
    }

    final oldTask = widget.initialTask;

    final task = TaskModel(
      id: oldTask?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      categoryId: _selectedCategory!.id,
      categoryName: _selectedCategory!.name,
      priority: _priority,
      deadline: _deadline,
      reminderAt: _reminderAt,
      isCompleted: oldTask?.isCompleted ?? false,
      createdAt: oldTask?.createdAt ?? DateTime.now(),
    );

    Navigator.pop(context, task);
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFA78BFA), size: 20),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white60),
      prefixIcon: Icon(icon, color: const Color(0xFFA78BFA)),
      filled: true,
      fillColor: cardColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.07),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primaryColor),
      ),
    );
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

  Widget _buildPriorityOption(TaskPriority priority) {
    final selected = _priority == priority;
    final color = _priorityColor(priority);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _priority = priority;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected
                ? color.withOpacity(0.18)
                : cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? color
                  : Colors.white.withOpacity(0.08),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                Icons.flag_rounded,
                color: color,
                size: 21,
              ),
              const SizedBox(height: 6),
              Text(
                priority.label,
                style: TextStyle(
                  color: selected ? color : Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateCard({
    required String title,
    required DateTime date,
    required IconData icon,
    required VoidCallback onTap,
    String? subtitle,
    Color color = primaryColor,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withOpacity(0.07),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: color.withOpacity(0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${_formatDate(date)} • ${_formatTime(date)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing ??
                const Icon(
                  Icons.edit_calendar_outlined,
                  color: Colors.white54,
                  size: 20,
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF17122A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Tugas' : 'Tambah Tugas',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _sectionTitle(
                'Informasi Tugas',
                Icons.assignment_outlined,
              ),
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration(
                  'Nama Tugas',
                  Icons.edit_note_rounded,
                ).copyWith(
                  hintText: 'Contoh: Membuat laporan praktikum',
                  hintStyle: const TextStyle(color: Colors.white38),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama tugas wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration(
                  'Deskripsi Tugas',
                  Icons.description_outlined,
                ).copyWith(
                  hintText: 'Tambahkan detail tugas jika diperlukan',
                  hintStyle: const TextStyle(color: Colors.white38),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 25),
              _sectionTitle(
                'Kategori Mata Kuliah',
                Icons.category_outlined,
              ),
              DropdownButtonFormField<TaskCategoryOption>(
                value: _selectedCategory,
                dropdownColor: cardColor,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration(
                  'Pilih Mata Kuliah',
                  Icons.menu_book_rounded,
                ),
                items: widget.categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category.name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Pilih kategori mata kuliah';
                  }
                  return null;
                },
              ),
              if (widget.categories.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Belum ada kategori. Tambahkan kategori terlebih dahulu.',
                    style: TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 25),
              _sectionTitle(
                'Prioritas Tugas',
                Icons.flag_outlined,
              ),
              Row(
                children: [
                  _buildPriorityOption(TaskPriority.low),
                  const SizedBox(width: 10),
                  _buildPriorityOption(TaskPriority.medium),
                  const SizedBox(width: 10),
                  _buildPriorityOption(TaskPriority.high),
                ],
              ),
              const SizedBox(height: 25),
              _sectionTitle(
                'Deadline Pengumpulan',
                Icons.calendar_month_rounded,
              ),
              _buildDateCard(
                title: 'Tanggal dan waktu deadline',
                date: _deadline,
                icon: Icons.event_available_rounded,
                color: const Color(0xFFF59E0B),
                onTap: _chooseDeadline,
                subtitle: 'Waktu batas pengumpulan tugas',
              ),
              const SizedBox(height: 25),
              _sectionTitle(
                'Pengaturan Reminder',
                Icons.notifications_active_outlined,
              ),
              if (_reminderAt == null)
                OutlinedButton.icon(
                  onPressed: _chooseReminder,
                  icon: const Icon(Icons.add_alarm),
                  label: const Text('Atur Waktu Reminder'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFA78BFA),
                    side: const BorderSide(color: primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                )
              else
                _buildDateCard(
                  title: 'Waktu pengingat',
                  date: _reminderAt!,
                  icon: Icons.notifications_active_rounded,
                  color: const Color(0xFF22C55E),
                  onTap: _chooseReminder,
                  subtitle: 'Pengingat sebelum deadline',
                  trailing: IconButton(
                    onPressed: () {
                      setState(() {
                        _reminderAt = null;
                      });
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              const SizedBox(height: 30),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _saveTask,
                  icon: Icon(
                    _isEditing ? Icons.save_rounded : Icons.add_task,
                  ),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan Tugas',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
