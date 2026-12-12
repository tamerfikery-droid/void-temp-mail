import 'package:flutter_test/flutter_test.dart';
import 'package:void_temp_mail/controller.dart';
import 'package:void_temp_mail/mail.dart';
import 'package:void_temp_mail/store.dart';

class MemoryVault extends Vault {
  Json saved = {};
  @override Future<Json> read() async => saved;
  @override Future<void> write(Json value) async { saved = value; }
}
class TestRepo extends MailTm {
  bool fail = false;
  @override Future<List<String>> domains() async {
    if (fail) throw MailError(504, 'Timeout');
    return ['example.test'];
  }
  @override Future<List<Json>> inbox(Mailbox b) async => [{'id':'m1','subject':'Hello'}];
  @override Future<Json> message(Mailbox b,String id) async => {'id':id,'subject':'Hello','text':'Test'};
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('favorite survives refresh, message detail and local storage', () async {
    final vault=MemoryVault();
    final c=MailController(TestRepo(),vault);
    final b=Mailbox(id:'b',address:'a@example.test',password:'x',token:'t',expires:DateTime.now().toUtc().add(const Duration(hours:1)),messages:[{'id':'m1'}]);
    c.boxes.add(b);
    await c.toggleFavorite(b,b.messages.first);
    expect(c.favorite(b.messages.first),isTrue);
    await c.refresh();
    expect(c.favorite(b.messages.first),isTrue);
    await c.detail(b,b.messages.first);
    expect(c.favorite(b.messages.first),isTrue);
    expect(objects(objects(vault.saved['boxes']).first['messages']).first['favorite'],isTrue);
    await c.toggleFavorite(b,b.messages.first);
    expect(c.favorite(b.messages.first),isFalse);
    c.dispose();
  });
  test('server indicator represents real success or failure', () async {
    final repo=TestRepo(); final c=MailController(repo,MemoryVault());
    await c.checkServer();expect(c.serverStatus,'online');expect(c.serverChecked,isNotNull);
    repo.fail=true;await c.checkServer();expect(c.serverStatus,'unavailable');
    c.dispose();
  });
  test('new preferences are saved locally', () async {
    final vault=MemoryVault();final c=MailController(TestRepo(),vault);
    await c.change((){c.palette='silver';c.expiryAlerts=false;});
    expect(vault.saved['palette'],'silver');expect(vault.saved['expiryAlerts'],isFalse);
    c.dispose();
  });
}
