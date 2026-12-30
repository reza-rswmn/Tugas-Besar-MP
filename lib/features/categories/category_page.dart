
import 'package:flutter/material.dart';
import '../tasks/task_storage.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  final TaskStorage _storage = TaskStorage();

  List<Map<String, String>> _categories = [];
  bool _isLoading = true;

  static const Color background = Color(0xFF100D1C);
  static const Color cardColor = Color(0xFF211A38);
  static const Color primaryColor = Color(0xFF8B5CF6);

  final List<Color> _colors = [
    const Color(0xFF8B5CF6),
    const Color(0xFF3B82F6),
    const Color(0xFFEC4899),
    const Color(0xFF14B8A6),
    const Color(0xFFF59E0B),
    const Color(0xFFEF4444),
  ];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final data = await _storage.loadCategories();

      if (!mounted) return;

      setState(() {
        _categories = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Gagal membaca kategori: $e');
    }
  }

  Color _getColor(int index) {
    return _colors[index % _colors.length];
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

  Future<void> _showCategoryDialog({String? categoryId}) async {
    final existing = categoryId == null
        ? null
        : _categories.firstWhere(
            (item) => item['id'] == categoryId,
          );

    final controller = TextEditingController(
      text: existing?['name'] ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            categoryId == null
                ? 'Tambah Kategori'
                : 'Edit Kategori',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Nama Mata Kuliah',
                hintText: 'Contoh: Pemrograman Mobile',
                labelStyle: const TextStyle(color: Colors.white70),
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF302747),
                prefixIcon: const Icon(
                  Icons.menu_book_rounded,
                  color: Color(0xFFA78BFA),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (value) {
                final name = (value ?? '').trim();

                if (name.isEmpty) {
                  return 'Nama mata kuliah wajib diisi';
                }

                final duplicate = _categories.any(
                  (category) =>
                      category['id'] != categoryId &&
                      category['name']!.toLowerCase() ==
                          name.toLowerCase(),
                );

                if (duplicate) {
                  return 'Kategori sudah tersedia';
                }

                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Batal',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(
                    dialogContext,
                    controller.text.trim(),
                  );
                }
              },
              child: Text(
                categoryId == null ? 'Tambah' : 'Simpan',
              ),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (!mounted || result == null) return;

    try {
      if (categoryId == null) {
        await _storage.addCategory(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: result,
        );
      } else {
        await _storage.updateCategory(
          id: categoryId,
          name: result,
        );
      }

      if (!mounted) return;

      await _loadCategories();

      _showMessage(
        categoryId == null
            ? 'Kategori berhasil ditambahkan'
            : 'Kategori berhasil diperbarui',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal menyimpan kategori: ${e.toString().replaceFirst('Bad state: ', '')}',
      );
    }
  }

  Future<void> _deleteCategory(String id, String name) async {
    try {
      // Memeriksa apakah kategori masih digunakan tugas.
      final tasks = await _storage.loadTasks();

      final isUsed = tasks.any(
        (task) => task.categoryId == id,
      );

      if (isUsed) {
        if (!mounted) return;

        _showMessage(
          'Kategori masih digunakan oleh tugas. '
          'Ubah kategori tugas terlebih dahulu.',
        );
        return;
      }

      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: cardColor,
            title: const Text(
              'Hapus Kategori?',
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              'Apakah kamu yakin ingin menghapus "$name"?',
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

      if (confirmed != true || !mounted) return;

      await _storage.deleteCategory(id);

      if (!mounted) return;

      await _loadCategories();

      _showMessage('Kategori berhasil dihapus');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus kategori: $e');
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.category_outlined,
            color: Colors.white30,
            size: 65,
          ),
          const SizedBox(height: 15),
          const Text(
            'Belum Ada Kategori',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Tambahkan mata kuliah pertamamu.',
            style: TextStyle(color: Colors.white54),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => _showCategoryDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Kategori'),
            style: FilledButton.styleFrom(
              backgroundColor: primaryColor,
            ),
          ),
        ],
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
        title: const Text(
          'Kategori Mata Kuliah',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryDialog(),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kategori'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF6D28D9),
                      Color(0xFF4338CA),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.category_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Kelola Mata Kuliahmu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Kelompokkan tugas berdasarkan mata kuliah '
                      'agar lebih terorganisir.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${_categories.length} Kategori Terdaftar',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'Daftar Kategori',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: primaryColor,
                        ),
                      )
                    : _categories.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            itemCount: _categories.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final category = _categories[index];
                              final id = category['id']!;
                              final name = category['name']!;

                              final color = _getColor(index);

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.06),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: color.withOpacity(0.18),
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      child: Icon(
                                        Icons.menu_book_rounded,
                                        color: color,
                                        size: 25,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      color: cardColor,
                                      icon: const Icon(
                                        Icons.more_vert,
                                        color: Colors.white70,
                                      ),
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          _showCategoryDialog(
                                            categoryId: id,
                                          );
                                        } else if (value == 'delete') {
                                          _deleteCategory(id, name);
                                        }
                                      },
                                      itemBuilder: (context) => [
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Text(
                                            'Edit',
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text(
                                            'Hapus',
                                            style: TextStyle(
                                              color: Colors.redAccent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
