import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'mail.dart';
import 'store.dart';
class MailController extends ChangeNotifier {
 final MailRepository repo; final Vault vault;
 MailController(this.repo,this.vault);
 final boxes=<Mailbox>[]; String? selected; bool busy=false,ready=false,auto=true,notifications=false,vibrate=false,lock=false,foreground=true,loadFailed=false; int interval=15; String theme='dark',language='system',profile='',error=''; Timer? timer; int tick=0;
 String palette='amber'; bool expiryAlerts=true;
 String serverStatus='unknown'; DateTime? serverChecked;
 final _warned=<String>{};
 static const palettes=['red','amber','silver'];
 static String normalizePalette(Object? value)=>value=='rose'?'red':palettes.contains(value)?str(value):'amber';
 bool favorite(Json m)=>m['favorite']==true;
 Future<void> toggleFavorite(Mailbox b,Json m)=>run(()async{
   if(b.pending||b.expiredAt(DateTime.now().toUtc()))return;
   final i=b.messages.indexWhere((v)=>v['id']==m['id']);
   if(i<0)return;
   b.messages[i]['favorite']=!favorite(b.messages[i]);
   await save();
 });
 void markServer(String status){
   serverStatus=status;serverChecked=DateTime.now();notifyListeners();
   unawaited(_syncWidget());
 }
 Future<void> _syncWidget()async{try{await platform.invokeMethod('widgetStatus',{'status':serverStatus,'checked':serverChecked?.millisecondsSinceEpoch??0});}catch(_){}}
 Future<void> checkServer()=>run(()async{try{await repo.domains();markServer('online');}catch(_){markServer('unavailable');rethrow;}});
 void warnExpiring(){
   if(!notifications||!expiryAlerts)return;
   final now=DateTime.now().toUtc();
   _warned.removeWhere((id)=>!active.any((b)=>b.id==id));
   for(final b in active){if(b.expires.difference(now).inSeconds<=300&&_warned.add(b.id)){
     unawaited(_notifyExpiry());
   }}
 }
 Future<void> _notifyExpiry()async{try{await platform.invokeMethod('notify',{'kind':'expiry','vibrate':vibrate});}catch(_){}}
 static const platform=MethodChannel('voidstudio/tempmail');
 List<Mailbox> get active=>boxes.where((b)=>!b.pending&&!b.expiredAt(DateTime.now().toUtc())).toList();
 Mailbox? get current {final a=active;return a.isEmpty?null:a.firstWhere((b)=>b.id==selected,orElse:()=>a.first);}
 Future<void> init()async {try{final j=await vault.read();boxes.addAll(objects(j['boxes']).map(Mailbox.fromJson));selected=j['selected'] as String?;auto=j['auto']!=false;notifications=j['notifications']==true;vibrate=j['vibrate']==true;lock=j['lock']==true;interval=[15,30,60].contains(j['interval'])?j['interval'] as int:15;theme='dark';language=str(j['language']).isEmpty?'system':str(j['language']);profile=str(j['profile']);palette=normalizePalette(j['palette']);expiryAlerts=j['expiryAlerts']!=false;if(j['designV121']!=true||j['palette']!=palette||j['theme']!='dark')await save();ready=true;}catch(_){error='Local storage unavailable';loadFailed=true;ready=true;}notifyListeners();if(loadFailed)return; timer=Timer.periodic(const Duration(seconds:1),(_){if(!foreground)return;tick++;warnExpiring();notifyListeners();if(!busy&&(boxes.any((b)=>!b.pending&&b.expiredAt(DateTime.now().toUtc()))||tick%interval==0&&(auto||boxes.any((b)=>b.pending)))){unawaited(refresh(fetch:auto));}});}
 Future<void> _saveTail=Future<void>.value();
 bool profileSaving=false;
 Future<void> save()=>_writeSnapshot();
 Future<void> _writeSnapshot({String? profileOverride}) {
   final next=_saveTail.then<void>((_) async {
     await vault.write({'boxes':boxes.map((b)=>b.toJson()).toList(),'selected':selected,'auto':auto,'notifications':notifications,'vibrate':vibrate,'lock':lock,'interval':interval,'theme':'dark','language':language,'profile':profileOverride??profile,'palette':normalizePalette(palette),'expiryAlerts':expiryAlerts,'designV12':true,'designV121':true});
     if(profileOverride!=null)profile=profileOverride;
   });
   _saveTail=next.then<void>((_) {},onError:(Object error,StackTrace stack) {});
   return next;
 }
 Future<void> updateProfile(String value)async{
   final name=value.trim();
   if(name.length>40)throw ArgumentError('Name too long');
   if(loadFailed||profileSaving)throw StateError('Local storage unavailable or busy');
   profileSaving=true;notifyListeners();
   try{await _writeSnapshot(profileOverride:name);}finally{profileSaving=false;notifyListeners();}
 }
 Future<void> run(Future<void> Function() fn)async {if(busy||loadFailed)return;busy=true;error='';notifyListeners();try{await fn();}on MailError catch(e){if(e.status>=500)markServer('unavailable');else if(e.status==429)markServer('limited');error=e.status==429?'Too many requests. Try later.':e.status==422?'Address unavailable or invalid.':e.message;}on SocketException{markServer('unavailable');error='Connection failed. Please retry.';}on TimeoutException{markServer('unavailable');error='Connection timed out. Please retry.';}catch(_){error='Connection or storage failed. Please retry.';}finally{busy=false;notifyListeners();}}
 Future<void> cleanup()async {final now=DateTime.now().toUtc();bool changed=false;for(final b in boxes){if(b.expiredAt(now)&&!b.pending){b.pending=true;b.messages.clear();changed=true;}}if(changed)await save();for(final b in boxes.where((b)=>b.pending).toList()){try{await repo.remove(b);boxes.remove(b);await save();}catch(_){error='Remote deletion pending; retry when online.';}}}
 Future<void> refresh({bool fetch=true})=>run(()async{await cleanup();final b=current;if(b==null||!fetch)return;final old={for(final m in b.messages)str(m['id']):m};final fresh=(await repo.inbox(b)).take(30).map(summary).toList();markServer('online');if(b.expiredAt(DateTime.now().toUtc())){await cleanup();return;}final hasNew=b.updated!=null&&fresh.any((m)=>!old.containsKey(str(m['id'])));b.messages=fresh.map((m)=>{...?old[str(m['id'])],...m}).toList();b.updated=DateTime.now().toUtc();await save();if(hasNew&&notifications){try{await platform.invokeMethod('notify',{'vibrate':vibrate});}catch(_){}}});
 Future<void> create(String address)=>run(()async{await cleanup();if(active.length>=5||boxes.length>=8){error='Mailbox limit reached; delete an address first.';return;}final b=await repo.create(address);boxes.add(b);selected=b.id;await save();});
 Future<void> select(Mailbox b)=>run(()async{selected=b.id;await save();});
 Future<void> delete(Mailbox b)=>run(()async{b.pending=true;b.messages.clear();await save();await cleanup();});
 Future<Json> detail(Mailbox b,Json m)async {if(b.pending||b.expiredAt(DateTime.now().toUtc()))throw MailError(0,'Mailbox expired');final cached=m.containsKey('text')?m:null;if(busy){if(cached!=null)return {...cached,'offline':true};throw MailError(0,'Please retry after refresh');}busy=true;notifyListeners();try{final full=safeMessage(await repo.message(b,str(m['id'])));if(b.pending||b.expiredAt(DateTime.now().toUtc()))throw MailError(0,'Mailbox expired');final i=b.messages.indexWhere((v)=>v['id']==m['id']);if(i>=0){b.messages[i]={...full,'favorite':favorite(b.messages[i])};await save();}return full;}catch(_){if(cached!=null&&!b.pending&&!b.expiredAt(DateTime.now().toUtc()))return {...cached,'offline':true};rethrow;}finally{busy=false;notifyListeners();}}
 Future<void> clear()=>run(()async{for(final b in boxes){b.pending=true;b.messages.clear();}profile='';selected=null;_warned.clear();serverStatus='unknown';serverChecked=null;unawaited(_syncWidget());await save();await cleanup();});
 Future<void> change(VoidCallback f)=>run(()async{f();await save();});
 @override void dispose(){timer?.cancel();super.dispose();}
}
