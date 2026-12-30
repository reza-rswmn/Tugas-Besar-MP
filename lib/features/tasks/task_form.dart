import 'package:flutter/material.dart';
import 'task_store.dart';

class TaskForm extends StatefulWidget {
  final Task? old;
  final TaskStore store;
  const TaskForm(this.store,this.old,{super.key});
  @override
  State<TaskForm> createState()=>_Form();
}
class _Form extends State<TaskForm>{
  final key=GlobalKey<FormState>();
  late final old=widget.old;
  late String title=old?.title??'',note=old?.note??'',course=old?.course??'';
  late int priority=old?.priority??1,category=old?.category??0,status=old?.done==true?2:old?.stage??0;
  late DateTime? due=old?.due;
  bool saving=false;
  Future<void> pick() async {
    final now=DateTime.now();
    final d=await showDatePicker(context:context,initialDate:due??now,
      firstDate:DateTime(2000),lastDate:DateTime(2100,12,31));
    if(d==null || !mounted)return;
    final time=await showTimePicker(context:context,initialTime:due==null?
      const TimeOfDay(hour:23,minute:59):TimeOfDay.fromDateTime(due!));
    if(time!=null && mounted)setState(()=>due=DateTime(d.year,d.month,d.day,time.hour,time.minute));
  }
  Future<void> submit() async{
    if(saving || !key.currentState!.validate())return;
    setState(()=>saving=true);
    final t=Task(old?.id??DateTime.now().microsecondsSinceEpoch.toString(),title.trim(),
      note:note.trim(),course:course.trim(),category:category,priority:priority,
      stage:status==2?(old?.stage??0):status,done:status==2,due:due);
    try{
      await widget.store.save(t);
      if(mounted)Navigator.pop(context,true);
    }catch(_){
      if(!mounted)return;
      setState(()=>saving=false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Gagal menyimpan. Periksa ruang penyimpanan.')));
    }
  }
  Widget field(String label,Widget child)=>Padding(padding:const EdgeInsets.only(bottom:18),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label,style:const TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:7),child]));
  Widget menu(List<String> names,int value,IconData icon,ValueChanged<int> change)=>
    DropdownButtonFormField<int>(initialValue:value,decoration:InputDecoration(prefixIcon:Icon(icon)),
      items:[for(int i=0;i<names.length;i++)DropdownMenuItem(value:i,child:Text(names[i]))],
      onChanged:(v){if(v!=null)change(v);});
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(old==null?'Tambah Tugas':'Edit Tugas')),
    body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:560),
      child:Form(key:key,child:SingleChildScrollView(padding:const EdgeInsets.all(20),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          field('Judul tugas *',TextFormField(initialValue:title,maxLength:150,
            decoration:const InputDecoration(prefixIcon:Icon(Icons.edit_note),hintText:'Masukkan judul tugas',counterText:''),
            validator:(v)=>(v??'').trim().isEmpty?'Judul wajib diisi':null,onChanged:(v)=>title=v)),
          field('Deskripsi',TextFormField(initialValue:note,maxLines:3,maxLength:5000,
            decoration:const InputDecoration(hintText:'Masukkan deskripsi',counterText:''),
            onChanged:(v)=>note=v)),
          field('Mata kuliah',TextFormField(initialValue:course,maxLength:100,
            decoration:const InputDecoration(prefixIcon:Icon(Icons.school_outlined),hintText:'Nama mata kuliah',counterText:''),
            onChanged:(v)=>course=v)),
          field('Kategori',menu(categories,category,Icons.folder_outlined,(v)=>category=v)),
          field('Tenggat',ListTile(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)),
            tileColor:const Color(0xFF262037),leading:const Icon(Icons.event),title:Text(stamp(due)),
            onTap:pick,trailing:due==null?const Icon(Icons.expand_more):IconButton(tooltip:'Hapus tenggat',
              onPressed:()=>setState(()=>due=null),icon:const Icon(Icons.close)))),
          field('Prioritas',menu(priorities,priority,Icons.flag_outlined,(v)=>priority=v)),
          field('Status',menu(statuses.take(3).toList(),status,Icons.check_circle_outline,(v)=>status=v)),
          DecoratedBox(decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),
            gradient:const LinearGradient(colors:[Color(0xFF9333EA),Color(0xFF7022BD)])),
            child:TextButton.icon(style:TextButton.styleFrom(foregroundColor:Colors.white,minimumSize:const Size(0,52)),
              onPressed:saving?null:submit,icon:const Icon(Icons.save_outlined),label:Text(saving?'Menyimpan…':'Simpan'))),
        ])))))));
}
