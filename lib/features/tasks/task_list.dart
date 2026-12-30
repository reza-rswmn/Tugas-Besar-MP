import 'dart:async';
import 'package:flutter/material.dart';
import 'task_store.dart';
import 'task_form.dart';
import 'task_detail.dart';

class TaskList extends StatefulWidget{
  final TaskStore store;
  const TaskList(this.store,{super.key});
  @override
  State<TaskList> createState()=>_ListState();
}
class _ListState extends State<TaskList>{
  late final store=widget.store;
  final search=TextEditingController();
  int filter=-1,sort=0;
  bool searching=false;
  late final Timer clock;
  @override
  void initState(){
    super.initState();
    clock=Timer.periodic(const Duration(minutes:1),(_)=>setState((){}));
  }
  @override
  void dispose(){clock.cancel();search.dispose();super.dispose();}
  Future<void> open(Widget page)async{
    final changed=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>page));
    if(changed==true && mounted)setState((){filter=-1;search.clear();searching=false;});
  }
  Future<void> toggle(Task t)async{
    final next=t.toggle();
    try{
      await store.save(next,action:statuses[next.status]);
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Perubahan gagal disimpan.')));
    }
  }
  Widget tile(Task t){
    final color=const [Color(0xFF86EFAC),Color(0xFFFCD34D),Color(0xFFFDA4AF)][t.priority];
    return Card(color:const Color(0xFF201B30),margin:const EdgeInsets.only(bottom:12),
      child:ListTile(contentPadding:const EdgeInsets.fromLTRB(0,6,12,6),horizontalTitleGap:4,
        leading:Checkbox(value:t.done,onChanged:store.busy?null:(_)=>toggle(t)),
        title:Text(t.title,style:TextStyle(fontSize:15,fontWeight:FontWeight.w600,
          decoration:t.done?TextDecoration.lineThrough:null)),
        subtitle:Text('${stamp(t.due)}\n${statuses[t.status]}',style:TextStyle(fontSize:12,
          color:t.status==3?const Color(0xFFFDA4AF):Colors.white70)),
        trailing:Container(padding:const EdgeInsets.symmetric(horizontal:7,vertical:4),
          decoration:BoxDecoration(color:color.withAlpha(30),borderRadius:BorderRadius.circular(7)),
          child:Text(priorities[t.priority],style:TextStyle(color:color,fontSize:12))),
        onTap:()=>open(TaskDetail(store,t.id))));
  }
  @override
  Widget build(BuildContext context)=>ListenableBuilder(listenable:store,builder:(context,child){
    final visible=store.select(search.text,filter,sort);
    return Scaffold(appBar:AppBar(
      title:searching?TextField(controller:search,autofocus:true,onChanged:(_)=>setState((){}),
        decoration:const InputDecoration(hintText:'Cari tugas',isDense:true)):const Text('Daftar Tugas'),
      actions:[
        IconButton(tooltip:'Cari',icon:Icon(searching?Icons.close:Icons.search),
          onPressed:()=>setState((){searching=!searching;search.clear();})),
        IconButton(tooltip:'Riwayat',icon:const Icon(Icons.history),onPressed:()=>open(TaskHistory(store.history))),
        PopupMenuButton<int>(tooltip:'Urutkan',icon:const Icon(Icons.sort),initialValue:sort,
          onSelected:(v)=>setState(()=>sort=v),itemBuilder:(_)=>const [
            PopupMenuItem(value:0,child:Text('Tenggat terdekat')),
            PopupMenuItem(value:1,child:Text('Prioritas tertinggi')),
            PopupMenuItem(value:2,child:Text('Terbaru')),
          ]),
      ]),
      body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:560),child:Column(children:[
        SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.all(12),
          child:Row(children:[for(final i in [-1,1,2,3,0]) Padding(padding:const EdgeInsets.symmetric(horizontal:4),
            child:ChoiceChip(label:Text(i<0?'Semua':statuses[i]),selected:i==filter,showCheckmark:false,
              selectedColor:const Color(0xFFC084FC),labelStyle:TextStyle(color:i==filter?Colors.black:Colors.white),
              onSelected:(_)=>setState(()=>filter=i)))])),
        Expanded(child:visible.isEmpty?Center(child:Text(store.tasks.isEmpty?'Tekan + untuk menambah tugas pertama.':'Tidak ada tugas yang cocok.')):
          ListView.builder(padding:const EdgeInsets.fromLTRB(16,4,16,104),itemCount:visible.length,
            itemBuilder:(_,i)=>tile(visible[i]))),
      ]))),
      floatingActionButton:FloatingActionButton(backgroundColor:const Color(0xFF9333EA),foregroundColor:Colors.white,
        shape:const CircleBorder(),tooltip:'Tambah tugas',onPressed:()=>open(TaskForm(store,null)),child:const Icon(Icons.add)));
  });
}
