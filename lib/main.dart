import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'mail.dart';
import 'controller.dart';
import 'store.dart';
import 'gold_ui.dart';
import 'vip_ads.dart';

void main(){WidgetsFlutterBinding.ensureInitialized();unawaited(vipAds.init());runApp(VoidApp(controller:MailController(MailTm(),Vault())));}
String tr(BuildContext c,String en,String ar)=>Localizations.localeOf(c).languageCode=='ar'?ar:en;
class VoidApp extends StatefulWidget {final MailController controller; const VoidApp({super.key,required this.controller});@override State<VoidApp> createState()=>_VoidAppState();}
class _VoidAppState extends State<VoidApp> with WidgetsBindingObserver {
 late final MailController c=widget.controller; bool unlocked=false,authenticating=false,wasAway=false; final auth=LocalAuthentication();
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);c.addListener(update);unawaited(c.init());}
 void update(){if(mounted)setState((){});}
 @override void didChangeAppLifecycleState(AppLifecycleState state){c.foreground=state==AppLifecycleState.resumed;if(state==AppLifecycleState.paused&&!authenticating){wasAway=true;if(c.lock){setState(()=>unlocked=false);}}if(state==AppLifecycleState.resumed&&wasAway){wasAway=false;unawaited(c.refresh(fetch:c.auto));}}
 Future<void> unlock()async{if(authenticating)return;setState(()=>authenticating=true);try{final ok=await auth.authenticate(localizedReason:'Unlock Void Temp Mail',options:const AuthenticationOptions(stickyAuth:true));if(mounted)setState(()=>unlocked=ok);}catch(_){if(mounted)setState(()=>unlocked=false);}finally{if(mounted)setState(()=>authenticating=false);}}
 @override void dispose(){WidgetsBinding.instance.removeObserver(this);c.removeListener(update);c.dispose();super.dispose();}
 ThemeData theme()=>voidTheme(Brightness.dark,c.palette);
 @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'void Temp Mail',theme:theme(),darkTheme:theme(),themeMode:ThemeMode.dark,locale:c.language=='system'?null:Locale(c.language),supportedLocales:const [Locale('en'),Locale('ar')],localizationsDelegates:GlobalMaterialLocalizations.delegates,key:ValueKey(c.lock&&!unlocked),home:!c.ready?const Scaffold(body:Center(child:CircularProgressIndicator())):c.loadFailed?const Scaffold(body:Center(child:Text('Secure storage unavailable. Restart the app.'))):c.lock&&!unlocked?Builder(builder:(context)=>Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.lock_outline,size:72),const SizedBox(height:20),Text(tr(context,'Private inbox','صندوق بريد خاص'),style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:20),FilledButton.icon(onPressed:authenticating?null:unlock,icon:const Icon(Icons.fingerprint),label:Text(tr(context,'Unlock with device credentials','فتح بقفل الجهاز')))]))))):Home(c:c,onLock:()=>setState(()=>unlocked=false)));
}
class Home extends StatefulWidget {final MailController c;final VoidCallback onLock;const Home({super.key,required this.c,required this.onLock});@override State<Home> createState()=>_HomeState();}
class _HomeState extends State<Home>{MailController get c=>widget.c;int tab=0;String query='';bool favoritesOnly=false;
 void toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<bool> confirm(String title,String body)async=>await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:Text(title),content:Text(body),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:Text(tr(d,'Cancel','إلغاء'))),FilledButton(onPressed:()=>Navigator.pop(d,true),child:Text(tr(d,'Confirm','تأكيد')))]))??false;
 Future<void> copy(String value)async{await Clipboard.setData(ClipboardData(text:value));if(mounted)toast(tr(context,'Copied','تم النسخ'));}
 Future<void> newMail({bool custom=false})async{if(c.busy)return;await c.run(()async{final domains=await c.repo.domains();c.markServer('online');if(domains.isEmpty)throw MailError(0,'No domains available');if(!mounted)return;final address=custom?await showDialog<String>(context:context,builder:(d)=>NewAddress(domains:domains,custom:true)):'void${randomSecret(12).toLowerCase()}@${domains.first}';if(address==null)return;await c.cleanup();if(c.active.length>=5||c.boxes.length>=8)throw MailError(0,'Mailbox limit reached');final b=await c.repo.create(address);c.markServer('online');c.boxes.add(b);c.selected=b.id;await c.save();});if(mounted&&c.current!=null){setState(()=>tab=0);await c.refresh();}}
 Future<void> delete(Mailbox b)async{if(await confirm(tr(context,'Delete mailbox?','حذف البريد؟'),tr(context,'Messages will be removed. Remote deletion may wait for internet.','ستُحذف الرسائل، وقد ينتظر الحذف من الخادم الاتصال بالإنترنت.')))await c.delete(b);}
 Widget panel(Widget child)=>GoldPanel(highlight:true,padding:const EdgeInsets.all(12),child:child);
 Widget heading(String s)=>Padding(padding:const EdgeInsets.only(top:12,bottom:2),child:Text(s,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)));
 Widget page(List<Widget> children)=>ListView(padding:const EdgeInsets.fromLTRB(16,10,16,24),children:[for(var i=0;i<children.length;i++) ...[if(i>0)const SizedBox(height:12),children[i]]]);
 String left(Mailbox b){final s=b.expires.difference(DateTime.now().toUtc()).inSeconds.clamp(0,3600);return '${(s~/60).toString().padLeft(2,'0')}:${(s%60).toString().padLeft(2,'0')}';}
 Future<void> showQr(String address)async{
   await showDialog<void>(context:context,builder:(d)=>AlertDialog(title:Text(tr(d,'Email QR code','رمز QR للبريد')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[ConstrainedBox(constraints:const BoxConstraints(maxWidth:220,maxHeight:220),child:AspectRatio(aspectRatio:1,child:QrImageView(data:address,backgroundColor:Colors.white))),const SizedBox(height:12),SelectableText(address,textDirection:TextDirection.ltr),Text(tr(d,'Anyone scanning this code can see the address.','يمكن لأي شخص يمسح الرمز رؤية العنوان.'))])),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:Text(tr(d,'Close','إغلاق')))]));
 }
 Widget serverCard(){
   final status=c.serverStatus;final scheme=Theme.of(context).colorScheme;
   final label=switch(status){'online'=>tr(context,'Last request succeeded','آخر طلب نجح'),'limited'=>tr(context,'Rate limited','تم بلوغ حد الطلبات'),'unavailable'=>tr(context,'Last request failed','آخر طلب فشل'),_=>tr(context,'Not checked','لم يتم الفحص')};
   final checked=c.serverChecked;
   return panel(ListTile(contentPadding:EdgeInsets.zero,leading:VoidTileIcon(icon:status=='online'?Icons.cloud_done_outlined:status=='unknown'?Icons.cloud_queue:Icons.cloud_off,color:status=='online'?scheme.primary:status=='unknown'?scheme.onSurfaceVariant:scheme.error),title:Text(label),subtitle:Text(checked==null?'Mail.tm':'Mail.tm • ${TimeOfDay.fromDateTime(checked.toLocal()).format(context)}'),trailing:IconButton(onPressed:c.busy?null:()=>c.checkServer(),tooltip:tr(context,'Check server','فحص الخادم'),icon:const Icon(Icons.refresh))));
 }
 Widget expiryBanner(){return Material(color:Theme.of(context).colorScheme.tertiaryContainer,child:ListTile(leading:const Icon(Icons.timer_outlined),title:Text(tr(context,'A mailbox expires within 5 minutes','ينتهي أحد عناوين البريد خلال 5 دقائق'))));}
 Widget serverPill(){
   final scheme=Theme.of(context).colorScheme;
   final status=c.serverStatus;
   final label=switch(status){'online'=>tr(context,'Last OK','آخر اتصال ناجح'),'limited'=>tr(context,'Limited','محدود'),'unavailable'=>tr(context,'Offline / error','خطأ اتصال'),_=>tr(context,'Unchecked','غير مفحوص')};
   final tint=status=='unavailable'||status=='limited'?scheme.error:status=='online'?scheme.primary:scheme.onSurfaceVariant;
   return Tooltip(message:c.serverChecked==null?tr(context,'Check Mail.tm','فحص Mail.tm'):'${tr(context,'Last check','آخر فحص')}: ${c.serverChecked!.toLocal()}',child:Material(color:Colors.transparent,child:InkWell(borderRadius:BorderRadius.circular(30),onTap:c.busy?null:()=>c.checkServer(),child:Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),decoration:BoxDecoration(color:tint.withValues(alpha:.10),borderRadius:BorderRadius.circular(30),border:Border.all(color:tint.withValues(alpha:.35))),child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.circle,size:9,color:tint),const SizedBox(width:6),Flexible(child:Text(label,style:TextStyle(color:tint,fontSize:12,fontWeight:FontWeight.w700),overflow:TextOverflow.ellipsis))])))));
 }
 int unopened(Mailbox? b)=>(b?.messages??[]).where((m)=>!m.containsKey('text')).length;
 void openVip(){Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>const VipPage()));}
 void notificationsPanel(){
   final b=c.current;
   showModalBottomSheet<void>(context:context,showDragHandle:true,isScrollControlled:true,builder:(d)=>SafeArea(child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr(d,'Inbox activity','نشاط الوارد'),style:Theme.of(d).textTheme.headlineSmall),const SizedBox(height:12),Text(tr(d,'${unopened(b)} messages not opened on this device','${unopened(b)} رسالة لم تُفتح على هذا الجهاز')),Text(b?.updated==null?tr(d,'No successful inbox sync yet','لم تتم مزامنة الوارد بعد'):'${tr(d,'Last sync','آخر تحديث')}: ${b!.updated!.toLocal().toString().substring(0,16)}'),const SizedBox(height:14),FilledButton.icon(onPressed:(){Navigator.pop(d);setState(()=>tab=1);},icon:const Icon(Icons.inbox_outlined),label:Text(tr(d,'Open inbox','فتح الوارد')))])))));
 }
 Widget actionButton(IconData icon,String label,VoidCallback? onTap,{bool filled=false}){
   final child=Row(mainAxisSize:MainAxisSize.min,children:[Icon(icon,size:18),const SizedBox(width:6),Flexible(child:Text(label,textAlign:TextAlign.center))]);
   return filled?FilledButton(onPressed:onTap,child:child):OutlinedButton(onPressed:onTap,child:child);
 }
 Widget addressCard(Mailbox? b){
   final scheme=Theme.of(context).colorScheme;
   final progress=b==null?0.0:(b.expires.difference(DateTime.now().toUtc()).inSeconds/3600).clamp(0.0,1.0).toDouble();
   return GoldPanel(highlight:true,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(tr(context,'YOUR TEMPORARY EMAIL ADDRESS','عنوان بريدك الإلكتروني المؤقت'),style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12,fontWeight:FontWeight.w700,letterSpacing:.7)),
     const SizedBox(height:22),
     LayoutBuilder(builder:(context,limits){
       final timer=ExpiryRing(progress:progress,time:b==null?'--:--':left(b),label:tr(context,'Expires in','ينتهي خلال'),size:limits.maxWidth>=360?116:92);
       final address=Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
         if(b!=null)SelectableText(b.address,textDirection:TextDirection.ltr,style:TextStyle(color:scheme.primary,fontSize:limits.maxWidth>=360?28:23,fontWeight:FontWeight.w800,height:1.18))else Text(tr(context,'Your inbox awaits','بريدك في انتظارك'),style:TextStyle(color:scheme.primary,fontSize:24,fontWeight:FontWeight.w800)),
         const SizedBox(height:9),
         if(b!=null)StatusTag(label:tr(context,'Active','نشط'),icon:Icons.check_circle_outline)else Text(tr(context,'Create an address to begin','أنشئ عنوانًا للبدء'),style:TextStyle(color:scheme.onSurfaceVariant)),
       ]);
       if(limits.maxWidth<250||MediaQuery.textScalerOf(context).scale(1)>1.35)return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[address,const SizedBox(height:14),Center(child:timer)]);
       return Row(crossAxisAlignment:CrossAxisAlignment.center,children:[Expanded(child:address),const SizedBox(width:10),timer]);
     }),
     const SizedBox(height:20),
     if(b!=null)Wrap(spacing:8,runSpacing:8,children:[
       actionButton(Icons.copy_outlined,tr(context,'Copy address','نسخ العنوان'),()=>copy(b.address),filled:true),
       actionButton(Icons.qr_code_2,tr(context,'QR Code','رمز QR'),()=>showQr(b.address)),
       actionButton(Icons.swap_horiz,tr(context,'Change','تغيير'),()=>setState(()=>tab=2)),
       actionButton(Icons.refresh,tr(context,'Refresh','تحديث'),c.busy?null:()=>c.refresh()),
       PopupMenuButton<String>(tooltip:tr(context,'Address options','خيارات العنوان'),icon:const Icon(Icons.more_horiz),onSelected:(v){if(v=='share'){Share.share(b.address);}else if(v=='delete'){unawaited(delete(b));}else if(v=='generate'){setState(()=>tab=2);}},itemBuilder:(_)=>[PopupMenuItem(value:'generate',child:Text(tr(context,'Change / new address','تغيير / عنوان جديد'))),PopupMenuItem(value:'share',child:Text(tr(context,'Share address','مشاركة العنوان'))),PopupMenuItem(value:'delete',enabled:!c.busy,child:Text(tr(context,'Delete mailbox','حذف البريد')))])
     ])else SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:c.busy?null:()=>newMail(),icon:const Icon(Icons.add),label:Text(tr(context,'Generate address','إنشاء بريد')))),
     const SizedBox(height:12),
     Row(children:[Icon(Icons.lock_outline,size:15,color:scheme.onSurfaceVariant),const SizedBox(width:6),Expanded(child:Text(tr(context,c.auto?'Auto-refresh • Encrypted local storage':'Manual refresh • Encrypted local storage',c.auto?'تحديث تلقائي • تخزين محلي مشفر':'تحديث يدوي • تخزين محلي مشفر'),style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12)))])
   ]));
 }
 Widget messageCard(Mailbox? b,Json m){
   final scheme=Theme.of(context).colorScheme;
   final from=object(m['from']);final address=str(from['address']);final name=str(from['name']);
   final subject=str(m['subject']);final intro=str(m['intro']);final when=DateTime.tryParse(str(m['createdAt']));
   final opened=m.containsKey('text');
   return GoldPanel(padding:EdgeInsets.zero,child:Material(color:Colors.transparent,borderRadius:BorderRadius.circular(17),child:InkWell(borderRadius:BorderRadius.circular(17),onTap:b==null||c.busy?null:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>MessagePage(c:c,b:b,m:m))),child:Padding(padding:const EdgeInsets.fromLTRB(12,12,8,12),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
     CircleAvatar(radius:21,backgroundColor:scheme.primary.withValues(alpha:.13),foregroundColor:scheme.primary,child:const Icon(Icons.mail_outline,size:22)),const SizedBox(width:10),
     Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(name.isEmpty?(address.isEmpty?tr(context,'Unknown sender','مرسل غير معروف'):address):name,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontWeight:opened?FontWeight.w500:FontWeight.w800,fontSize:15)),if(name.isNotEmpty&&address.isNotEmpty)Text(address,maxLines:1,overflow:TextOverflow.ellipsis,textDirection:TextDirection.ltr,style:TextStyle(color:scheme.onSurfaceVariant,fontSize:11)),const SizedBox(height:4),Text(subject.isEmpty?tr(context,'No subject','بلا عنوان'):subject,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(color:scheme.onSurfaceVariant,fontWeight:FontWeight.w600)),if(intro.isNotEmpty)Text(intro,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12))])),
     Column(crossAxisAlignment:CrossAxisAlignment.end,children:[if(when!=null)Text(TimeOfDay.fromDateTime(when.toLocal()).format(context),style:TextStyle(color:scheme.onSurfaceVariant,fontSize:11)),if(!opened)Padding(padding:const EdgeInsets.only(top:6),child:Icon(Icons.circle,size:9,color:scheme.primary)),IconButton(tooltip:tr(context,'Toggle favorite','تغيير المفضلة'),onPressed:b==null||c.busy?null:()=>c.toggleFavorite(b,m),icon:Icon(c.favorite(m)?Icons.star_rounded:Icons.star_border_rounded,size:20,color:c.favorite(m)?scheme.primary:scheme.onSurfaceVariant))])
   ])))));
 }
 Widget emptyInbox()=>GoldPanel(child:Column(children:[Icon(Icons.mark_email_unread_outlined,size:42,color:Theme.of(context).colorScheme.primary),const SizedBox(height:8),Text(tr(context,'No messages to display','لا توجد رسائل للعرض'),textAlign:TextAlign.center),const SizedBox(height:4),Text(tr(context,'New mail will appear after the next successful refresh.','ستظهر الرسائل بعد التحديث الناجح التالي.'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)]));
 Widget dashboard(){
   final b=c.current;final scheme=Theme.of(context).colorScheme;
   final messages=b?.messages??[];
   return RefreshIndicator(onRefresh:()=>c.refresh(),child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(16,12,16,22),children:[
     if(MediaQuery.sizeOf(context).width<460||MediaQuery.textScalerOf(context).scale(1)>1.2)...[Align(alignment:AlignmentDirectional.centerStart,child:serverPill()),const SizedBox(height:12)],addressCard(b),const SizedBox(height:22),
     Wrap(spacing:8,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:[Text(tr(context,'Live Inbox','الوارد المباشر'),style:TextStyle(color:scheme.primary,fontWeight:FontWeight.w800,fontSize:23)),if(b!=null)StatusTag(label:tr(context,'${unopened(b)} unopened','${unopened(b)} غير مفتوحة'))]),
     Row(children:[Expanded(child:Text(b==null?tr(context,'No active mailbox','لا يوجد بريد نشط'):c.auto?tr(context,'Auto refresh: ${c.interval-c.tick%c.interval}s','التحديث بعد: ${c.interval-c.tick%c.interval} ث'):tr(context,'Manual refresh','تحديث يدوي'),style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12))),TextButton.icon(onPressed:(){setState(()=>tab=1);},icon:const Icon(Icons.search,size:18),label:Text(tr(context,'All mail','كل الرسائل')))]),
     if(messages.isEmpty)emptyInbox(),for(final m in messages.take(30))Padding(padding:const EdgeInsets.only(bottom:9),child:messageCard(b,m)),
     const SizedBox(height:10),Text(tr(context,'Avoid temporary mail for important accounts or sensitive data.','تجنب البريد المؤقت للحسابات المهمة أو البيانات الحساسة.'),style:Theme.of(context).textTheme.bodySmall),TextButton(onPressed:()=>openExternal(context,'https://mail.tm'),child:const Text('Powered by Mail.tm'))
   ]));
 }
 Widget inbox(){
   final b=c.current;final entries=(b?.messages??[]).where((m)=>(!favoritesOnly||c.favorite(m))&&('${m['subject']} ${object(m['from'])['address']} ${object(m['from'])['name']} ${m['intro']}').toLowerCase().contains(query.toLowerCase())).toList();
   return RefreshIndicator(onRefresh:()=>c.refresh(),child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
     Row(children:[IconButton(onPressed:()=>setState(()=>tab=0),tooltip:tr(context,'Back to overview','العودة للرئيسية'),icon:const Icon(Icons.arrow_back)),Expanded(child:Text(tr(context,'All messages','كل الرسائل'),style:Theme.of(context).textTheme.headlineSmall)),IconButton(onPressed:c.busy?null:()=>c.refresh(),tooltip:tr(context,'Refresh','تحديث'),icon:const Icon(Icons.refresh))]),
     if(b!=null)Text(b.address,textDirection:TextDirection.ltr),const SizedBox(height:12),
     TextFormField(initialValue:query,onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr(context,'Search messages','البحث في الرسائل'))),
     Align(alignment:AlignmentDirectional.centerStart,child:FilterChip(label:Text(tr(context,'Favorites','المفضلة')),avatar:const Icon(Icons.star_outline),selected:favoritesOnly,onSelected:(v)=>setState(()=>favoritesOnly=v))),const SizedBox(height:12),
     if(entries.isEmpty)emptyInbox(),for(final m in entries)Padding(padding:const EdgeInsets.only(bottom:9),child:messageCard(b,m))
   ]));
 }
 Widget history(){
   final scheme=Theme.of(context).colorScheme;
   return page([
     heading(tr(context,'Generate & manage','إنشاء وإدارة البريد')),
     VoidActionButton(label:tr(context,'Generate random email','إنشاء بريد عشوائي'),icon:Icons.add_circle_outline,onPressed:c.busy?null:()=>newMail(),primary:true),
     VoidActionButton(label:tr(context,'Custom username & domain','اسم ونطاق مخصص'),icon:Icons.edit_outlined,onPressed:c.busy?null:()=>newMail(custom:true)),
     const SizedBox(height:2),serverCard(),
     heading(tr(context,'Your addresses','عناوينك')),
     Text(tr(context,'Up to 5 active mailboxes. Expired mailboxes are not accessible.','حتى 5 عناوين نشطة. العناوين المنتهية لا يمكن فتحها.'),style:TextStyle(color:scheme.onSurfaceVariant)),
     for(final b in c.active)GoldPanel(highlight:b.id==c.current?.id,padding:const EdgeInsets.all(8),child:ListTile(
       contentPadding:const EdgeInsetsDirectional.only(start:4,end:0),
       leading:VoidTileIcon(icon:b.id==c.current?.id?Icons.verified_rounded:Icons.mail_outline,selected:b.id==c.current?.id),
       title:Text(b.address,textDirection:TextDirection.ltr,softWrap:true,style:const TextStyle(fontWeight:FontWeight.w700)),
       subtitle:Row(children:[Icon(Icons.access_time,size:15,color:scheme.onSurfaceVariant),const SizedBox(width:5),Flexible(child:Text(left(b),style:TextStyle(color:scheme.onSurfaceVariant)))]),
       onTap:c.busy?null:()async{await c.select(b);if(mounted)setState(()=>tab=0);await c.refresh();},
       trailing:IconButton(onPressed:c.busy?null:()=>delete(b),tooltip:tr(context,'Delete mailbox','حذف البريد'),icon:Icon(Icons.delete_outline,color:scheme.error)))),
     if(c.active.isEmpty)panel(Text(tr(context,'No active addresses','لا توجد عناوين نشطة'))),
     if(c.boxes.any((b)=>b.pending))panel(Text(tr(context,'Some remote deletions are pending. Reconnect and refresh.','بعض عمليات الحذف من الخادم قيد الانتظار. اتصل بالإنترنت وحدّث.'))),
     const VoidTestBanner()
   ]);
 }
 Widget setting(String label,IconData icon,bool value,ValueChanged<bool> change)=>SwitchListTile(
   contentPadding:const EdgeInsets.symmetric(horizontal:4,vertical:5),secondary:Icon(icon,color:Theme.of(context).colorScheme.onSurfaceVariant),title:Text(label),value:value,onChanged:c.busy?null:change);
 Widget pick(String title,IconData icon,String value,Map<String,String> choices,ValueChanged<String> change,{bool themeColors=false}){
   final s=Theme.of(context).colorScheme;
   const dots={'red':Color(0xffff4054),'amber':signatureGold,'silver':Color(0xffd1d3d7)};
   return Padding(padding:const EdgeInsets.symmetric(horizontal:4,vertical:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Row(children:[Icon(icon,size:22,color:s.onSurfaceVariant),const SizedBox(width:10),Expanded(child:Text(title,style:TextStyle(color:s.onSurfaceVariant)))]),const SizedBox(height:8),
     Container(padding:const EdgeInsets.symmetric(horizontal:12),decoration:BoxDecoration(border:Border.all(color:s.onSurfaceVariant.withValues(alpha:.3)),color:Colors.white.withValues(alpha:.035),borderRadius:BorderRadius.circular(12)),child:DropdownButtonHideUnderline(child:DropdownButton<String>(isExpanded:true,value:choices.containsKey(value)?value:choices.keys.first,onChanged:c.busy?null:(v){if(v!=null)change(v);},items:choices.entries.map((e)=>DropdownMenuItem(value:e.key,child:Row(children:[if(themeColors)...[Icon(Icons.circle,size:12,color:dots[e.key]),const SizedBox(width:8)],Expanded(child:Text(e.value,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w600)))]))).toList())))
   ]));
 }
 Future<void> profile()async{
   final result=await showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>LocalProfileDialog(controller:c));
   if(mounted&&result==true)toast(tr(context,'Local profile saved','تم حفظ الملف الشخصي محليًا'));
 }
 Widget settings(){
   final s=Theme.of(context).colorScheme;
   return page([
     heading(tr(context,'Preferences','التفضيلات')),
     panel(Column(children:[
       pick(tr(context,'Language','اللغة'),Icons.translate,c.language,{'system':tr(context,'System','النظام'),'en':'English','ar':'العربية'},(v)=>c.change(()=>c.language=v)),
       pick(tr(context,'Color theme','ألوان الثيم'),Icons.palette_outlined,c.palette,{'red':tr(context,'Crimson Red','أحمر قرمزي'),'amber':tr(context,'Signature Gold','ذهبي فاخر'),'silver':tr(context,'Obsidian Silver','فضي داكن')},(v)=>c.change(()=>c.palette=v),themeColors:true),
       setting(tr(context,'Automatic refresh','التحديث التلقائي'),Icons.refresh,c.auto,(v)=>c.change(()=>c.auto=v)),
       pick(tr(context,'Refresh interval','مدة التحديث'),Icons.timer_outlined,'${c.interval}',{'15':'15 s','30':'30 s','60':'60 s'},(v)=>c.change(()=>c.interval=int.parse(v))),
       setting(tr(context,'New mail notifications (app open)','إشعارات الرسائل (أثناء فتح التطبيق)'),Icons.notifications_none,c.notifications,(v)async{if(v){try{final ok=await MailController.platform.invokeMethod<bool>('notificationPermission')??false;if(!ok){if(mounted)toast(tr(context,'Permission not granted','لم يتم منح الإذن'));return;}}catch(_){return;}}await c.change(()=>c.notifications=v);}),
       setting(tr(context,'Expiry alert (5 min, app open)','تنبيه قبل الانتهاء (5 دقائق أثناء فتح التطبيق)'),Icons.timer_outlined,c.expiryAlerts,(v)=>c.change(()=>c.expiryAlerts=v)),
       setting(tr(context,'Vibration','الاهتزاز'),Icons.vibration,c.vibrate,(v)=>c.change(()=>c.vibrate=v))
     ])),
     heading(tr(context,'Privacy & security','الخصوصية والأمان')),
     panel(Column(children:[
       ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4,vertical:5),leading:Icon(Icons.person_outline,color:s.primary),title:Text(tr(context,'Optional local profile','ملف محلي اختياري')),subtitle:Text(c.profile.isEmpty?tr(context,'No cloud account','بدون حساب سحابي'):c.profile),trailing:Icon(Icons.edit_outlined,color:s.primary),onTap:c.profileSaving?null:profile),
       setting(tr(context,'Device lock / fingerprint','قفل الجهاز / البصمة'),Icons.fingerprint,c.lock,(v)async{try{final ok=await LocalAuthentication().authenticate(localizedReason:'Confirm device credentials',options:const AuthenticationOptions(stickyAuth:true));if(ok){await c.change(()=>c.lock=v);if(v)widget.onLock();}}catch(_){if(mounted)toast(tr(context,'Set a device lock first','اضبط قفل الجهاز أولاً'));}}),
       ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4,vertical:5),leading:Icon(Icons.delete_forever_outlined,color:s.error),title:Text(tr(context,'Delete my data','حذف بياناتي'),style:TextStyle(color:s.error)),onTap:c.busy||c.profileSaving?null:()async{if(await confirm(tr(context,'Delete all mailboxes?','حذف كل العناوين؟'),tr(context,'Local messages and profile will be erased. Remote deletion retries when connected.','سيتم حذف الرسائل والملف المحلي وإعادة محاولة الحذف من الخادم عند الاتصال.'))){await c.clear();try{await vipAds.clear();}catch(_){if(mounted)toast(tr(context,'VIP data could not be cleared','تعذر حذف بيانات VIP'));}}})
     ])),
     heading('VOID STUDIO'),
     panel(Column(children:[
       ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4,vertical:5),leading:Icon(Icons.workspace_premium_outlined,color:s.primary),title:const Text('VOID VIP'),subtitle:Text(tr(context,'Optional test rewards — no payment','مكافآت اختبارية اختيارية — بدون دفع'),style:TextStyle(color:s.primary)),onTap:openVip),
       ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4,vertical:5),leading:Icon(Icons.widgets_outlined,color:s.primary),title:Text(tr(context,'Home screen widget','ويدجت الشاشة الرئيسية')),subtitle:Text(tr(context,'Long press your launcher > Widgets > void Temp Mail','اضغط مطولًا على الشاشة الرئيسية ثم الأدوات واختر void Temp Mail')),onTap:()=>showDialog<void>(context:context,builder:(d)=>AlertDialog(title:Text(tr(d,'Home widget','ويدجت الشاشة الرئيسية')),content:Text(tr(d,'Add the widget from your launcher. It opens the app and shows the last server check, never your email or messages.','أضف الويدجت من الشاشة الرئيسية. يفتح التطبيق ويعرض آخر فحص للخادم فقط دون البريد أو الرسائل.')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:Text(tr(d,'Close','إغلاق')))]))),
       ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4,vertical:5),leading:Icon(Icons.info_outline,color:s.primary),title:Text(tr(context,'About & privacy','حول التطبيق والخصوصية')),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AboutPage())))
     ]))
   ]);
 }
 @override Widget build(BuildContext context){
   final scheme=Theme.of(context).colorScheme;
   return Scaffold(
     appBar:AppBar(backgroundColor:Theme.of(context).scaffoldBackgroundColor,scrolledUnderElevation:0,leadingWidth:54,leading:Padding(padding:const EdgeInsetsDirectional.only(start:12,end:4),child:Image.asset('assets/icon.png')),titleSpacing:2,toolbarHeight:72,title:Row(children:[Flexible(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text('Void',style:TextStyle(color:scheme.primary,fontSize:26,fontWeight:FontWeight.w900,height:1.05),maxLines:1),Text('Temp Mail',style:TextStyle(fontSize:12,color:scheme.onSurfaceVariant),maxLines:1)])),if(MediaQuery.sizeOf(context).width>=460&&MediaQuery.textScalerOf(context).scale(1)<=1.2)...[const SizedBox(width:10),Flexible(child:serverPill())]]),actions:[
       if(c.busy)const Padding(padding:EdgeInsets.all(8),child:SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2))),
       if(tab>=2&&MediaQuery.sizeOf(context).width<460&&MediaQuery.textScalerOf(context).scale(1)<=1.2)Tooltip(message:c.serverStatus=='online'?tr(context,'Last request succeeded','آخر طلب نجح'):tr(context,'Server status','حالة الخادم'),child:Padding(padding:const EdgeInsets.symmetric(horizontal:5),child:Icon(Icons.circle,size:10,color:c.serverStatus=='online'?scheme.primary:c.serverStatus=='unknown'?scheme.onSurfaceVariant:scheme.error))),
       IconButton(tooltip:tr(context,'Inbox activity','نشاط الوارد'),onPressed:notificationsPanel,icon:Stack(clipBehavior:Clip.none,children:[Icon(Icons.notifications_none_rounded,color:scheme.primary,size:27),if(unopened(c.current)>0)PositionedDirectional(end:0,top:0,child:Icon(Icons.circle,size:9,color:scheme.primary))])),
       Padding(padding:const EdgeInsetsDirectional.only(end:8),child:TextButton(onPressed:openVip,style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:7,vertical:7)),child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.workspace_premium_outlined,color:scheme.primary,size:26),Text(tr(context,'Premium','مميز'),style:TextStyle(color:scheme.primary,fontSize:10))])))
     ],bottom:PreferredSize(preferredSize:const Size.fromHeight(1),child:Divider(height:1,color:scheme.primary.withValues(alpha:.23)))),
     body:Column(children:[if(c.error.isNotEmpty)Material(color:scheme.errorContainer,child:ListTile(title:Text(c.error),trailing:IconButton(onPressed:c.busy?null:()=>c.refresh(),icon:const Icon(Icons.refresh)))),if(c.active.any((b)=>b.expires.difference(DateTime.now().toUtc()).inSeconds<=300))expiryBanner(),Expanded(child:AnimatedSwitcher(duration:const Duration(milliseconds:220),transitionBuilder:(child,animation)=>FadeTransition(opacity:animation,child:child),child:KeyedSubtree(key:ValueKey(tab),child:[dashboard,inbox,history,settings][tab]())))]),
     bottomNavigationBar:VoidNavigation(selected:tab<2?0:tab-1,onSelected:(i)=>setState(()=>tab=i==0?0:i+1),labels:[tr(context,'Inbox','الوارد'),tr(context,'Generate','إنشاء'),tr(context,'Settings','الإعدادات')])
   );
 }

}
class LocalProfileDialog extends StatefulWidget {
 final MailController controller;
 const LocalProfileDialog({super.key,required this.controller});
 @override State<LocalProfileDialog> createState()=>_LocalProfileDialogState();
}
class _LocalProfileDialogState extends State<LocalProfileDialog> {
 late final TextEditingController name=TextEditingController(text:widget.controller.profile);
 bool saving=false;String? error;
 @override void dispose(){name.dispose();super.dispose();}
 Future<void> persist({bool remove=false})async{
   if(saving)return;
   final value=remove?'':name.text.trim();
   if(!remove&&(value.isEmpty||value.length>40)){
     setState(()=>error=tr(context,'Enter a name of 1–40 characters','اكتب اسمًا من 1 إلى 40 حرفًا'));return;
   }
   setState((){saving=true;error=null;});
   try{await widget.controller.updateProfile(value);if(mounted)Navigator.of(context).pop(true);}
   catch(_){if(mounted)setState((){saving=false;error=tr(context,'Unable to save locally. Please try again.','تعذر الحفظ المحلي. حاول مرة أخرى.');});}
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!saving,child:AlertDialog(
   icon:Icon(Icons.person_outline,color:Theme.of(context).colorScheme.primary,size:34),
   title:Text(tr(context,'Local profile','ملف شخصي محلي')),
   content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(tr(context,'Your display name stays on this device. No cloud account is created.','اسم العرض يبقى على هذا الجهاز فقط. لا يتم إنشاء حساب سحابي.')),
     const SizedBox(height:16),TextField(controller:name,enabled:!saving,maxLength:40,textInputAction:TextInputAction.done,onSubmitted:(_)=>persist(),onChanged:(_){if(error!=null)setState(()=>error=null);},decoration:InputDecoration(labelText:tr(context,'Display name','اسم العرض'),errorText:error)),
     if(saving)const LinearProgressIndicator()
   ])),actions:[
     if(widget.controller.profile.isNotEmpty)TextButton(onPressed:saving?null:()=>persist(remove:true),child:Text(tr(context,'Remove profile','حذف الملف'))),
     TextButton(onPressed:saving?null:()=>Navigator.of(context).pop(false),child:Text(tr(context,'Cancel','إلغاء'))),
     FilledButton(onPressed:saving?null:()=>persist(),child:Text(tr(context,'Save','حفظ')))
   ]));
}
class NewAddress extends StatefulWidget{final List<String> domains;final bool custom;const NewAddress({super.key,required this.domains,required this.custom});@override State<NewAddress> createState()=>_NewAddressState();}
class _NewAddressState extends State<NewAddress>{late String domain=widget.domains.first;late final ctl=TextEditingController(text:widget.custom?'':'void${randomSecret(12).toLowerCase()}');String? err;@override void dispose(){ctl.dispose();super.dispose();}@override Widget build(BuildContext context)=>AlertDialog(title:Text(tr(context,'Create mailbox','إنشاء بريد')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:ctl,autocorrect:false,maxLength:30,decoration:InputDecoration(labelText:tr(context,'Username','اسم المستخدم'),errorText:err)),DropdownButton<String>(isExpanded:true,value:domain,items:widget.domains.map((d)=>DropdownMenuItem(value:d,child:Text(d,overflow:TextOverflow.ellipsis))).toList(),onChanged:(v)=>setState(()=>domain=v??domain))])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr(context,'Cancel','إلغاء'))),FilledButton(onPressed:(){final s=ctl.text.trim().toLowerCase();if(!validUser(s)){setState(()=>err=tr(context,'Use 3–30 letters or digits','استخدم 3 إلى 30 حرفًا لاتينيًا أو رقمًا'));return;}Navigator.pop(context,'$s@$domain');},child:Text(tr(context,'Create','إنشاء')))]);}
Future<void> openExternal(BuildContext context,String url)async{if(!isWebLink(url))return;final allowed=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:Text(tr(d,'Open external link?','فتح رابط خارجي؟')),content:SelectableText(url,textDirection:TextDirection.ltr),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:Text(tr(d,'Cancel','إلغاء'))),FilledButton(onPressed:()=>Navigator.pop(d,true),child:Text(tr(d,'Open','فتح')))]));if(allowed==true){try{await launchUrl(Uri.parse(url),mode:LaunchMode.externalApplication);}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Unable to open link')));}}}
class MessagePage extends StatefulWidget{final MailController c;final Mailbox b;final Json m;const MessagePage({super.key,required this.c,required this.b,required this.m});@override State<MessagePage> createState()=>_MessagePageState();}
class _MessagePageState extends State<MessagePage>{late Future<Json> future=Future.microtask(()=>widget.c.detail(widget.b,widget.m));bool showHtml=false,saving=false;@override void initState(){super.initState();widget.c.addListener(update);}@override void dispose(){widget.c.removeListener(update);super.dispose();}void update(){if(mounted)setState((){});}Future<void> download(Json a)async{if(saving)return;setState(()=>saving=true);try{final bytes=await widget.c.repo.attachment(widget.b,str(a['downloadUrl']));if(widget.b.pending||widget.b.expiredAt(DateTime.now().toUtc()))throw MailError(0,'Expired');final ok=await MailController.platform.invokeMethod<bool>('saveAttachment',{'name':str(a['filename']),'bytes':bytes});if(mounted&&ok==true)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr(context,'File saved','تم حفظ الملف'))));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr(context,'Download failed','تعذر التنزيل'))));}finally{if(mounted)setState(()=>saving=false);}}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr(context,'Message','الرسالة'))),body:widget.b.pending||widget.b.expiredAt(DateTime.now().toUtc())||(widget.c.lock&&!widget.c.foreground)?Center(child:Text(tr(context,'Mailbox expired or locked','انتهت صلاحية البريد أو تم قفله'))):FutureBuilder<Json>(future:future,builder:(context,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());if(s.hasError||!s.hasData)return Center(child:FilledButton(onPressed:()=>setState(()=>future=widget.c.detail(widget.b,widget.m)),child:Text(tr(context,'Retry','إعادة المحاولة'))));final m=s.data!;final plain=str(m['text']),html=str(m['htmlText']);return ListView(padding:const EdgeInsets.all(20),children:[Text(str(m['subject']),style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:8),SelectableText(str(object(m['from'])['address'])),Text(str(m['createdAt'])),if(m['offline']==true)Text(tr(context,'Offline copy','نسخة محفوظة')),const Divider(),if(html.isNotEmpty)SwitchListTile(title:Text(tr(context,'Safe HTML text view','عرض HTML كنص آمن')),value:showHtml,onChanged:(v)=>setState(()=>showHtml=v)),SelectableText(showHtml||plain.isEmpty?html:plain),if(m['links'] is List)for(final link in m['links'] as List)TextButton(onPressed:()=>openExternal(context,str(link)),child:Text(str(link),maxLines:2,overflow:TextOverflow.ellipsis)),for(final a in objects(m['attachments']))ListTile(leading:const Icon(Icons.attach_file),title:Text(str(a['filename'])),subtitle:Text(tr(context,'Save file (max 10 MB)','حفظ الملف (10 ميجابايت كحد أقصى)')),onTap:saving?null:()=>download(a)),const SizedBox(height:15),Text(tr(context,'Remote images and active HTML are blocked. Be careful with links and attachments.','تم حجب الصور الخارجية ومحتوى HTML النشط. احذر الروابط والمرفقات.'))]);}));}
class AboutPage extends StatelessWidget{const AboutPage({super.key});@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tr(context,'About','حول التطبيق'))),body:ListView(padding:const EdgeInsets.all(24),children:[Image.asset('assets/icon.png',height:100),const SizedBox(height:12),Text('void Temp Mail • VOID STUDIO',style:Theme.of(context).textTheme.titleLarge),const Text('1.3.0'),const SizedBox(height:20),Text(tr(context,'Mail is hosted by Mail.tm. Addresses, credentials and received messages are processed by that provider. The app stores credentials and cached messages in encrypted local storage. No cloud profile or payment. Optional Google test ads may process device and connection data; mail content is not supplied to the ad SDK. Mailboxes expire locally after one hour; remote deletion is retried while the app is open. Files you export may remain on your device.','تستضيف Mail.tm البريد وتعالج العناوين وبيانات الاعتماد والرسائل. يحفظ التطبيق بيانات الاعتماد والرسائل المؤقتة محليًا بتشفير. لا يوجد حساب سحابي أو دفع. قد تعالج إعلانات Google الاختبارية الاختيارية بيانات الجهاز والاتصال دون إرسال محتوى البريد إلى SDK الإعلانات. تنتهي صلاحية البريد محليًا بعد ساعة ويعاد طلب الحذف أثناء فتح التطبيق. قد تبقى الملفات التي صدّرتها على جهازك.')),TextButton(onPressed:()=>openExternal(context,'https://mail.tm'),child:const Text('Mail.tm')),TextButton(onPressed:()=>openExternal(context,'https://docs.mail.tm'),child:const Text('API documentation'))]));}

class VipPage extends StatelessWidget {
 const VipPage({super.key});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('VOID VIP')),body:AnimatedBuilder(animation:vipAds,builder:(context,_) {
   final gold=Theme.of(context).colorScheme.primary;final v=vipAds;final remaining=v.balance.expires?.difference(DateTime.now()).inSeconds??0;
   return ListView(padding:const EdgeInsets.all(20),children:[
     GoldPanel(highlight:true,padding:const EdgeInsets.all(22),child:Column(children:[Icon(Icons.workspace_premium,color:gold,size:58),Text(v.active?'VOID VIP':'VOID FREE',style:TextStyle(color:gold,fontSize:30,fontWeight:FontWeight.w800)),Text(v.active?tr(context,'Ad-free test membership','عضوية اختبارية بدون إعلانات'):tr(context,'Optional rewards — no payment','مكافآت اختيارية بدون دفع')),if(v.active)Text('${remaining~/3600}h ${(remaining%3600)~/60}m ${remaining%60}s',style:TextStyle(color:gold,fontSize:22))])),
     const SizedBox(height:16),Text(tr(context,'Test mode only — no real earnings','وضع الاختبار فقط — لا توجد أرباح حقيقية')),
     const SizedBox(height:12),Text(tr(context,'VIP points: ${v.balance.points}/5','نقاط VIP: ${v.balance.points}/5'),style:Theme.of(context).textTheme.titleLarge),
     const SizedBox(height:8),LinearProgressIndicator(value:v.balance.points/5),const SizedBox(height:16),
     if(!v.allowed)FilledButton(onPressed:v.ready&&!v.busy?v.enable:null,child:Text(tr(context,'Enable test ads','تفعيل إعلانات الاختبار'))),
     if(v.privacyRequired)TextButton(onPressed:v.busy?null:v.privacy,child:Text(tr(context,'Ad privacy choices','خيارات خصوصية الإعلانات'))),
     FilledButton.icon(onPressed:v.canShow&&!v.busy&&v.balance.points<5?v.watchReward:null,icon:const Icon(Icons.play_circle_outline),label:Text(tr(context,'Watch optional test ad (+1 point)','شاهد إعلانًا اختياريًا (+1 نقطة)'))),
     for(final offer in VipBalance.offers.entries)GoldPanel(padding:const EdgeInsets.all(8),child:ListTile(title:Text(tr(context,'VIP for ${offer.value} hours','VIP لمدة ${offer.value} ساعة')),subtitle:Text(tr(context,'${offer.key} points • No ads','${offer.key} نقاط • بدون إعلانات')),trailing:TextButton(onPressed:v.ready&&!v.busy&&!v.active&&v.balance.points>=offer.key?()=>v.redeem(offer.key):null,child:Text(tr(context,'Activate','تفعيل'))))),
     if(v.busy)const Padding(padding:EdgeInsets.all(12),child:LinearProgressIndicator()),
     if(v.status.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(v.status)),
     TextButton(onPressed:v.canShow&&!v.busy?v.previewInterstitial:null,child:Text(tr(context,'Preview full-screen test ad (no reward)','معاينة إعلان اختبار بملء الشاشة (بدون مكافأة)'))),
     Text(tr(context,'Watching ads is optional. All mail functions remain free. VIP removes test ads until expiry. No purchase or subscription.','مشاهدة الإعلانات اختيارية. كل وظائف البريد مجانية. VIP يزيل إعلانات الاختبار حتى انتهاء العضوية. لا شراء أو اشتراك.'))
   ]);
 }));
}
