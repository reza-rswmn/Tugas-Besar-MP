import 'package:flutter/material.dart';
import 'features/tasks/task_store.dart';
import 'features/tasks/task_list.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store=TaskStore(LocalStorage());
  try {
    await store.load();
  } catch (_) {
    runApp(const MaterialApp(home: Scaffold(body: SafeArea(child: Center(
      child: Text('Data lokal gagal dibaca. Periksa izin penyimpanan lalu muat ulang.'))))));
    return;
  }
  runApp(MaterialApp(
    title:'TUNTASIN',debugShowCheckedModeBanner:false,
    theme: ThemeData(
      useMaterial3:true,
      colorScheme: ColorScheme.fromSeed(seedColor:const Color(0xFFA855F7),brightness:Brightness.dark),
      scaffoldBackgroundColor:const Color(0xFF0F0B18),
      appBarTheme:const AppBarTheme(backgroundColor:Color(0xFF0F0B18)),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:const Color(0xFF262037),
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)),
    ),home:TaskList(store)));
}
