import 'package:flutter_test/flutter_test.dart';
import 'package:void_temp_mail/mail.dart';
void main(){
 test('validates custom usernames',(){expect(validUser('abc_123'),true);expect(validUser('a@b.com'),false);expect(validUser('ab'),false);});
 test('generates secret with expected length',(){expect(randomSecret().length,32);});
 test('rejects non-http URLs',(){expect(isWebLink('javascript:alert(1)'),false);expect(isWebLink('https://a.example/path'),true);expect(isWebLink('https://user@example.org'),false);});
 test('HTML contains no script or remote image content',(){expect(safeText('<p>Hello</p><script>bad()</script><img src="https://tracker.example">'), 'Hello');expect(safeLinks('<a href="javascript:bad()">bad</a><a href="https://example.com">ok</a>'),['https://example.com']);});
 test('expiration boundary',(){final date=DateTime.utc(2026,1,1);final b=Mailbox(id:'a',address:'a@example.test',password:'x',token:'t',expires:date);expect(b.expiredAt(date),true);expect(b.expiredAt(date.subtract(const Duration(seconds:1))),false);});
 test('secure provider origin',(){final api=MailTm();expect(api.uri('/messages?page=1').host,'api.mail.tm');expect(()=>api.uri('https://example.com/'),throwsA(isA<MailError>()));});
 test('message sanitization keeps no raw HTML',(){final m=safeMessage({'id':'1','html':['<p>hello</p><script>bad</script>']});expect(m['htmlText'],'hello');expect(m.containsKey('html'),false);});
}
