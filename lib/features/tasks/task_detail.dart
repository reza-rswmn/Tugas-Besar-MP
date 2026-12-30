import 'package:flutter/material.dart';
import 'task_store.dart';
import 'task_form.dart';

class TaskDetail extends StatelessWidget{
  final TaskStore store;
  final String id;
  const TaskDetail(this.store,this.id,{super.key});
  Future<void> remove(BuildContext context,Task t) async{
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Hapus tugas?'),content:Text(t.title),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Hapus'))]));
    if(ok!=true || !context.mounted)return;
    try{
      await store.save(t,delete:true);
      if(context.mounted)Navigator.pop(context,true);
    }catch(_){
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Gagal menghapus tugas.')));
    }
  }
  @override
  Widget build(BuildContext context){
    final t=store.tasks.where((e)=>e.id==id).firstOrNull;
    if(t==null)return const Scaffold(body:Center(child:Text("Tugas sudah dihapus.")));
    return Scaffold(appBar:AppBar(title:const Text('Detail Tugas')),body:SafeArea(child:ListView(
      padding:const EdgeInsets.all(20),children:[
        Text(t.title,style:Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height:14),Text(t.note.isEmpty?'Tanpa deskripsi':t.note),
        const SizedBox(height:20),
        Card(color:const Color(0xFF201B30),child:Column(children:[
          ListTile(leading:const Icon(Icons.school_outlined),title:Text(t.course.isEmpty?'Tanpa mata kuliah':t.course)),
          ListTile(leading:const Icon(Icons.folder_outlined),title:Text(categories[t.category])),
          ListTile(leading:const Icon(Icons.event),title:Text(stamp(t.due))),
          ListTile(leading:const Icon(Icons.flag_outlined),title:Text('Prioritas ${priorities[t.priority]}')),
          ListTile(leading:const Icon(Icons.check_circle_outline),title:Text(statuses[t.status])),
        ])),
        const SizedBox(height:20),
        FilledButton.icon(icon:const Icon(Icons.edit_outlined),label:const Text('Edit tugas'),onPressed:()async{
          final changed=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>TaskForm(store,t)));
          if(changed==true && context.mounted)Navigator.pop(context,true);
        }),
        TextButton.icon(icon:const Icon(Icons.delete_outline),label:const Text('Hapus tugas'),
          style:TextButton.styleFrom(foregroundColor:Colors.redAccent),onPressed:()=>remove(context,t)),
      ])));
  }
}

class TaskHistory extends StatelessWidget{
  final List<String> items;
  const TaskHistory(this.items,{super.key});
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Riwayat Tugas')),
    body:items.isEmpty?const Center(child:Text('Belum ada perubahan.')):ListView.builder(
      itemCount:items.length,itemBuilder:(_,i){
        final entry=items[i];
        final split=entry.lastIndexOf('\n');
        return ListTile(leading:const Icon(Icons.history,color:Color(0xFFC084FC)),
          title:Text(entry.substring(0,split)),subtitle:Text(entry.substring(split+1)));
      }));
}
