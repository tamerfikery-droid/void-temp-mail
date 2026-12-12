import 'package:flutter_test/flutter_test.dart';
import 'package:void_temp_mail/vip_ads.dart';
void main(){
 final now=DateTime.utc(2026,12,12);
 test('reward points are capped and redeem correct durations',(){
   var b=const VipBalance();for(var i=0;i<7;i++){b=b.earn();}expect(b.points,5);
   for(final e in VipBalance.offers.entries){final v=b.redeem(e.key,now);expect(v.points,5-e.key);expect(v.expires,now.add(Duration(hours:e.value)));expect(v.active(now),true);expect(v.active(v.expires!),false);}
 });
 test('insufficient balance or active membership cannot redeem',(){expect(()=>const VipBalance().redeem(1,now),throwsStateError);final b=const VipBalance(points:5).redeem(1,now);expect(()=>b.redeem(3,now),throwsStateError);});
 test('VIP survives local serialization',(){final b=const VipBalance(points:5).redeem(3,now);final restored=VipBalance.fromJson(b.toJson());expect(restored.points,b.points);expect(restored.expires,b.expires);});
}
