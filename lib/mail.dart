import 'package:html/dom.dart' as dom;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:html/parser.dart' as html;

typedef Json = Map<String, dynamic>;
String str(dynamic v) => v?.toString() ?? '';
Json object(dynamic v) => v is Map ? Map<String,dynamic>.from(v) : {};
List<Json> objects(dynamic v) => v is List ? v.whereType<Map>().map(object).toList() : [];
String randomSecret([int length=32]) { final r=Random.secure(); const chars='abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'; return List.generate(length, (_) => chars[r.nextInt(chars.length)]).join(); }
bool validUser(String s) => RegExp(r'^[a-z0-9][a-z0-9._-]{2,29}$').hasMatch(s);
String cut(String s,int n)=>s.length>n?s.substring(0,n):s;
String safeText(String source) {
  final d=html.parse(cut(source,500000));
  for(final e in d.querySelectorAll('script,style,iframe,object,embed,svg,form,head,template,noscript,img,video,audio')) { e.remove(); }
  for(final e in d.querySelectorAll('br,p,div,li,tr,h1,h2,h3,blockquote')) { e.append(dom.Text('\n')); }
  return (d.body?.text??'').trim();
}
List<String> safeLinks(String source) {
  final d=html.parse(cut(source,500000));
  return d.querySelectorAll('a[href]').map((e)=>e.attributes['href']??'').where(isWebLink).toSet().take(20).toList();
}
bool isWebLink(String s) { final u=Uri.tryParse(s); return u!=null && ['http','https'].contains(u.scheme) && u.host.isNotEmpty && u.userInfo.isEmpty; }
class MailError implements Exception { final int status; final String message; MailError(this.status,this.message); @override String toString()=>message; }
class Mailbox {
  final String id,address,password,token; final DateTime expires; bool pending;
  List<Json> messages; DateTime? updated;
  Mailbox({required this.id,required this.address,required this.password,required this.token,required this.expires,this.pending=false,List<Json>? messages,this.updated}):messages=messages??[];
  bool expiredAt(DateTime now)=>!now.isBefore(expires);
  Json toJson()=>{'id':id,'address':address,'password':password,'token':token,'expires':expires.toIso8601String(),'pending':pending,'messages':messages,'updated':updated?.toIso8601String()};
  factory Mailbox.fromJson(Json j)=>Mailbox(id:str(j['id']),address:str(j['address']),password:str(j['password']),token:str(j['token']),expires:DateTime.parse(str(j['expires'])),pending:j['pending']==true,messages:objects(j['messages']),updated:DateTime.tryParse(str(j['updated'])));
}
abstract class MailRepository {
 Future<List<String>> domains(); Future<Mailbox> create(String address); Future<List<Json>> inbox(Mailbox b); Future<Json> message(Mailbox b,String id); Future<void> remove(Mailbox b); Future<Uint8List> attachment(Mailbox b,String path);
}
class MailTm implements MailRepository {
  final HttpClient _client=HttpClient()..connectionTimeout=const Duration(seconds:12);
  static const host='api.mail.tm';
  Uri uri(String path) { final u=Uri.parse(path); if(u.hasScheme||u.hasAuthority||!path.startsWith('/')||path.startsWith('//')) throw MailError(0,'Invalid API path'); return Uri.https(host,u.path,u.hasQuery?u.queryParameters:null); }
  Future<Uint8List> _request(String method,String path,{String? token,Json? body,int limit=4000000}) async {
    final req=await _client.openUrl(method,uri(path)).timeout(const Duration(seconds:15));
    req.followRedirects=false; req.headers.set('Accept','application/ld+json, application/json, */*');
    if(token!=null) req.headers.set('Authorization','Bearer $token');
    if(body!=null){req.headers.contentType=ContentType.json; final bytes=utf8.encode(jsonEncode(body)); req.contentLength=bytes.length; req.add(bytes);}
    final res=await req.close().timeout(const Duration(seconds:20));
    if(res.statusCode<200||res.statusCode>=300){await res.drain<void>().timeout(const Duration(seconds:15)); throw MailError(res.statusCode,'HTTP ${res.statusCode} - $method $path');}
    final data=BytesBuilder(copy:false);
    await for(final part in res.timeout(const Duration(seconds:20))){if(data.length+part.length>limit)throw MailError(0,'Response exceeds size limit');data.add(part);}
    return data.takeBytes();
  }
  Future<Json> _json(String method,String path,{String? token,Json? body})async=>object(jsonDecode(utf8.decode(await _request(method,path,token:token,body:body))));
  @override Future<List<String>> domains()async=>objects((await _json('GET','/domains'))['hydra:member']).where((d)=>d['isActive']==true&&d['isPrivate']!=true).map((d)=>str(d['domain'])).where((s)=>s.isNotEmpty).toList();
  @override Future<Mailbox> create(String address) async {
    final password=randomSecret(); final body={'address':address,'password':password};
    final account=await _json('POST','/accounts',body:body); final auth=await _json('POST','/token',body:body);
    final id=str(account['id']),token=str(auth['token']); if(id.isEmpty||token.isEmpty)throw MailError(0,'Invalid provider response');
    return Mailbox(id:id,address:address,password:password,token:token,expires:DateTime.now().toUtc().add(const Duration(hours:1)));
  }
  Future<T> _authorized<T>(Mailbox b,Future<T> Function(String) action)async {try{return await action(b.token);}on MailError catch(e){if(e.status!=401)rethrow;final a=await _json('POST','/token',body:{'address':b.address,'password':b.password});final t=str(a['token']);if(t.isEmpty)rethrow;return action(t);}}
  @override Future<List<Json>> inbox(Mailbox b)=>_authorized(b,(t)async=>objects((await _json('GET','/messages?page=1',token:t))['hydra:member']));
  @override Future<Json> message(Mailbox b,String id)=>_authorized(b,(t)=>_json('GET','/messages/${Uri.encodeComponent(id)}',token:t));
  @override Future<void> remove(Mailbox b)async {try{await _authorized(b,(t)=>_request('DELETE','/accounts/${Uri.encodeComponent(b.id)}',token:t));}on MailError catch(e){if(e.status!=404)rethrow;}}
  @override Future<Uint8List> attachment(Mailbox b,String path) {if(!path.startsWith('/messages/')||!path.contains('/attachment'))throw MailError(0,'Invalid attachment path');return _authorized(b,(t)=>_request('GET',path,token:t,limit:10000000));}
}
Json summary(Json j)=>{'id':str(j['id']),'subject':cut(str(j['subject']),500),'intro':cut(str(j['intro']),500),'from':{'address':cut(str(object(j['from'])['address']),300),'name':cut(str(object(j['from'])['name']),300)},'createdAt':str(j['createdAt']),'hasAttachments':j['hasAttachments']==true};
Json safeMessage(Json j){final raw=j['html'];final source=raw is List?raw.map(str).join('\n'):str(raw);return {...summary(j),'text':cut(str(j['text']),30000),'htmlText':cut(safeText(source),30000),'links':safeLinks(source),'attachments':objects(j['attachments']).take(20).map((a)=>{'filename':cut(str(a['filename']),200),'downloadUrl':str(a['downloadUrl']),'size':a['size']}).toList()};}
