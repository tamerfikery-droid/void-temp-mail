import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:void_temp_mail/controller.dart';
import 'package:void_temp_mail/gold_ui.dart';
import 'package:void_temp_mail/mail.dart';
import 'package:void_temp_mail/main.dart';
import 'package:void_temp_mail/store.dart';

class DesignVault extends Vault {
  Json saved;
  DesignVault([Json? initial]):saved=initial??{};
  @override Future<Json> read() async=>saved;
  @override Future<void> write(Json value) async {saved=value;}
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('signature default for new installs and migration from old default',()async{
    for(final initial in <Json>[{}, {'theme':'system','palette':'violet'}]){
      final vault=DesignVault(initial);final c=MailController(MailTm(),vault);
      try {await c.init();expect(c.palette,'amber');expect(c.theme,'dark');expect(vault.saved['designV12'],true);}finally{c.dispose();}
    }
  });
  test('existing custom theme is retained',()async{
    final vault=DesignVault({'theme':'light','palette':'ocean'});final c=MailController(MailTm(),vault);
    try {await c.init();expect(c.palette,'ocean');expect(c.theme,'light');}finally{c.dispose();}
  });
  testWidgets('small phone dashboard and generate navigation',(tester)async{
    tester.view.physicalSize=const Size(320,720);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final c=MailController(MailTm(),DesignVault());
    addTearDown(c.dispose);
    c.boxes.add(Mailbox(id:'demo',address:'long-example-username@example.test',password:'test',token:'test',expires:DateTime.now().toUtc().add(const Duration(minutes:59)),messages:[{'id':'m','subject':'Hello','from':{'address':'sender@example.test'},'intro':'Sample message'}]));
    await tester.pumpWidget(MaterialApp(theme:voidTheme(Brightness.dark,'amber'),home:Home(c:c,onLock:(){})));
    await tester.pumpAndSettle();
    expect(find.byType(ExpiryRing),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.tap(find.text('Generate'));await tester.pumpAndSettle();
    expect(find.text('Generate random email'),findsOneWidget);
    expect(find.text('Custom username & domain'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('expiry ring fits high text scale',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:MediaQuery(data:const MediaQueryData(textScaler:TextScaler.linear(2)),child:const Center(child:ExpiryRing(progress:.5,time:'30:00',label:'Expires in',size:92))))));
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
  });
}
