import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:void_temp_mail/controller.dart';
import 'package:void_temp_mail/mail.dart';
import 'package:void_temp_mail/main.dart';
import 'package:void_temp_mail/store.dart';

class ProfileVault extends Vault {
  Json saved = {};
  bool fail = false;
  @override Future<Json> read() async => saved;
  @override Future<void> write(Json value) async {
    if(fail)throw StateError('storage failed');
    saved=value;
  }
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('local profile saves during a mail operation and survives reload',()async{
    final vault=ProfileVault();final c=MailController(MailTm(),vault);
    final hold=Completer<void>();
    final network=c.run(()async{await hold.future;await c.save();});
    try{
      expect(c.busy,isTrue);
      await c.updateProfile('  Void User  ');
      expect(c.profile,'Void User');expect(vault.saved['profile'],'Void User');
    }finally{hold.complete();await network;c.dispose();}
    final restored=MailController(MailTm(),vault);
    try{await restored.init();expect(restored.profile,'Void User');await restored.updateProfile('');expect(vault.saved['profile'],'');}finally{restored.dispose();}
  });
  test('failed profile write preserves previous name; subsequent save succeeds',()async{
    final vault=ProfileVault();final c=MailController(MailTm(),vault);
    try{await c.updateProfile('Original');vault.fail=true;await expectLater(c.updateProfile('New'),throwsStateError);expect(c.profile,'Original');expect(c.profileSaving,isFalse);vault.fail=false;await c.updateProfile('New');expect(vault.saved['profile'],'New');}finally{c.dispose();}
  });
  testWidgets('dialog validates name and saves with its own controller lifecycle',(tester)async{
    final vault=ProfileVault();final c=MailController(MailTm(),vault);addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>showDialog<bool>(context:context,builder:(_)=>LocalProfileDialog(controller:c)),child:const Text('Edit'))))));
    await tester.tap(find.text('Edit'));await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));await tester.pumpAndSettle();expect(find.text('Enter a name of 1–40 characters'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'Void User');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(c.profile,'Void User');expect(find.byType(LocalProfileDialog),findsNothing);expect(tester.takeException(),isNull);
  });
}
