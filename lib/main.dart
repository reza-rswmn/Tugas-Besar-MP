
import 'package:flutter/material.dart';

import 'features/tasks/task_list_page.dart';
import 'features/tasks/task_form_page.dart';
import 'features/tasks/task_storage.dart';
import 'features/categories/category_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TuntasinApp());
}

class TuntasinApp extends StatelessWidget {
  const TuntasinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TUNTASIN',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B5CF6),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF100D1C),
      ),
      home: const MainNavigationPage(),
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() =>
      _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  final TaskStorage _storage = TaskStorage();

  List<TaskCategoryOption> _categories = [];

  int _selectedIndex = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  // Membaca kategori dari penyimpanan lokal.
  Future<void> _loadCategories() async {
    try {
      final data = await _storage.loadCategories();

      if (!mounted) return;

      setState(() {
        _categories = data.map((category) {
          return TaskCategoryOption(
            id: category['id']!,
            name: category['name']!,
          );
        }).toList();

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat kategori: $e'),
        ),
      );
    }
  }

  // Mengatur perpindahan halaman.
  Future<void> _onNavigationTap(int index) async {
    if (index == 0) {
      await _loadCategories();
    }

    if (!mounted) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF100D1C),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF8B5CF6),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF100D1C),

      body: IndexedStack(
        index: _selectedIndex,
        children: [
          TaskListPage(
            categories: _categories,
          ),
          const CategoryPage(),
        ],
      ),

      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF211A38),
        indicatorColor: const Color(0xFF6D28D9),
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onNavigationTap,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Tugas',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: 'Mata Kuliah',
          ),
        ],
      ),
    );
  }
}
