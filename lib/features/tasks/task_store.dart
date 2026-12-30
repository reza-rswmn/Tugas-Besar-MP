import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const priorities = ['Rendah','Sedang','Tinggi'];
const statuses = ['Belum mulai','Dalam proses','Selesai','Terlambat'];
const categories = ['Tanpa kategori','Kuliah','Praktikum','Proyek','Lainnya'];
String two(int n) => n.toString().padLeft(2,'0');
String stamp(DateTime? d) => d == null ? 'Tanpa tenggat' :
  '${d.day}/${d.month}/${d.year} · ${two(d.hour)}:${two(d.minute)}';

class Task {
  final String id, title, note, course;
  final int priority, stage, category;
  final DateTime? due;
  final bool done;
  const Task(this.id,this.title,{this.note='',this.course='',this.priority=1,
    this.stage=0,this.category=0,this.due,this.done=false});
  int get status => done ? 2 : (due?.isBefore(DateTime.now()) ?? false) ? 3 : stage;
  Task toggle() => Task(id,title,note:note,course:course,priority:priority,
    category:category,stage:stage,due:due,done:!done);
  Map<String,dynamic> toJson() => {'id':id,'title':title,'note':note,'course':course,
    'priority':priority,'stage':stage,'category':category,'due':due?.toIso8601String(),'done':done};
  factory Task.fromJson(Map<String,dynamic> j) => Task(j['id'],j['title'],note:j['note'],
    course:j['course'],priority:j['priority'],stage:j['stage'],category:j['category'],
    due:j['due']==null ? null : DateTime.parse(j['due']),done:j['done']);
}

abstract class Storage {
  Future<String?> read();
  Future<void> write(String value);
}
class LocalStorage implements Storage {
  final prefs = SharedPreferencesAsync();
  static const key = 'tuntasin.modul2.v2';
  @override
  Future<String?> read() => prefs.getString(key);
  @override
  Future<void> write(String value) => prefs.setString(key,value);
}

class TaskStore extends ChangeNotifier {
  final Storage storage;
  TaskStore(this.storage);
  List<Task> tasks=[];
  List<String> history=[];
  bool busy=false;
  Future<void> load() async {
    final raw=await storage.read();
    if(raw!=null){
      final data=jsonDecode(raw);
      tasks=[for(final row in data['tasks']) Task.fromJson(row)];
      history=List<String>.from(data['history']);
    }
  }
  List<Task> select(String query,int filter,int sort){
    final q=query.trim().toLowerCase();
    final result=tasks.where((t)=>(filter<0 || t.status==filter) &&
      '${t.title} ${t.note} ${t.course}'.toLowerCase().contains(q)).toList();
    if(sort!=2){
      result.sort((a,b){
        if(sort==1 && a.priority!=b.priority) return b.priority.compareTo(a.priority);
        if(a.due==null) return b.due==null ? 0 : 1;
        return b.due==null ? -1 : a.due!.compareTo(b.due!);
      });
    }
    return result;
  }
  Future<void> save(Task t,{bool delete=false,String? action}) async {
    if(busy) throw StateError('Sedang menyimpan');
    busy=true;
    notifyListeners();
    try {
      final next=[...tasks];
      final i=next.indexWhere((a)=>a.id==t.id);
      if(delete){next.removeAt(i);}else if(i<0){next.insert(0,t);}else{next[i]=t;}
      final label=action ?? (delete?'Dihapus':i<0?'Ditambahkan':'Diedit');
      final log=['$label · ${t.title}\n${stamp(DateTime.now())}',...history];
      await storage.write(jsonEncode({'tasks':next,'history':log}));
      tasks=next;
      history=log;
    } finally {
      busy=false;
      notifyListeners();
    }
  }
}
