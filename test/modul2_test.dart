import 'package:flutter_test/flutter_test.dart';
import 'package:tubes/features/tasks/task_store.dart';

class Memory implements Storage {
  String? data;
  @override
  Future<String?> read() async=>data;
  @override
  Future<void> write(String value)async{data=value;}
}

void main(){
  test('Tambah, edit, cari, urutkan, centang, baca ulang dan hapus',()async{
    final disk=Memory();
    final store=TaskStore(disk);
    const t=Task('1','Kerkom',stage:1);
    await store.save(t);
    await store.save(const Task('2','Ujian',priority:2));
    await store.save(const Task('1','Kerkom MP',stage:1));
    expect(store.select('KER',1,0).single.title,'Kerkom MP');
    expect(store.select('',-1,1).first.id,'2');
    await store.save(store.tasks.last.toggle(),action:'Selesai');
    final next=TaskStore(disk);
    await next.load();
    final done=next.select('',2,0).single;
    expect(done.toggle().status,1);
    await next.save(done,delete:true);
    await store.load();
    expect(store.tasks.single.id,'2');
    expect(store.history.length,5);
    expect(store.history.first,contains('Dihapus'));
  });
  test('Tenggat lewat dan pembatalan selesai',(){
    final t=Task('3','Laporan',due:DateTime(2020));
    expect(t.status,3);
    expect(t.toggle().status,2);
    expect(t.toggle().toggle().status,3);
  });
}
