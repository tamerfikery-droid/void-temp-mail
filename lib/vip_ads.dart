import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// Test-only. No publisher ad unit IDs are used to request ads.
const testBannerId = 'ca-app-pub-3940256099942544/6300978111';
const testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
const testRewardId = 'ca-app-pub-3940256099942544/5224354917';
class VipBalance {
  final int points;
  final DateTime? expires;
  const VipBalance({this.points=0,this.expires});
  bool active(DateTime now)=>expires?.isAfter(now)??false;
  static const offers={1:1,3:6,5:24};
  VipBalance earn()=>VipBalance(points:(points+1).clamp(0,5).toInt(),expires:expires);
  VipBalance redeem(int cost,DateTime now){
    final hours=offers[cost];
    if(hours==null||points<cost||active(now))throw StateError('Offer unavailable');
    return VipBalance(points:points-cost,expires:now.add(Duration(hours:hours)));
  }
  Map<String,dynamic> toJson()=>{'points':points,'expires':expires?.toUtc().toIso8601String()};
  factory VipBalance.fromJson(Map<String,dynamic> j)=>VipBalance(points:(j['points'] is int?j['points'] as int:0).clamp(0,5).toInt(),expires:DateTime.tryParse(j['expires'] is String?j['expires'] as String:''));
}
final vipAds=VipAds();
class VipAds extends ChangeNotifier {
  static const _store=FlutterSecureStorage(aOptions:AndroidOptions(encryptedSharedPreferences:true));
  static const _key='void_vip_test_v1';
  VipBalance balance=const VipBalance();
  bool ready=false,allowed=false,busy=false,privacyRequired=false;
  String status='';
  Timer? _timer;
  bool get active=>balance.active(DateTime.now());
  bool get canShow=>kDebugMode&&ready&&allowed&&!active;
  Future<void> init()async{
    if(!kDebugMode)return;
    try{final raw=await _store.read(key:_key);if(raw!=null)balance=VipBalance.fromJson(Map<String,dynamic>.from(jsonDecode(raw) as Map));ready=true;}catch(_){status='VIP storage unavailable';}
    _timer??=Timer.periodic(const Duration(seconds:1),(_)=>notifyListeners());notifyListeners();
  }
  Future<void> _save(VipBalance next)async{await _store.write(key:_key,value:jsonEncode(next.toJson()));balance=next;notifyListeners();}
  Future<void> clear()async{if(!ready)return;if(busy)throw StateError('VIP busy');await _save(const VipBalance());allowed=false;notifyListeners();}
  Future<void> _refreshConsent()async{
    privacyRequired=await ConsentInformation.instance.getPrivacyOptionsRequirementStatus()==PrivacyOptionsRequirementStatus.required;
    allowed=await ConsentInformation.instance.canRequestAds();
    if(allowed)await MobileAds.instance.initialize();
    status=allowed?'Test ads enabled':'Ads unavailable: consent or configuration required';
  }
  Future<void> enable()async{
    if(!ready||busy||!kDebugMode)return;
    busy=true;allowed=false;status='';notifyListeners();
    final done=Completer<void>();
    void finish(){if(!done.isCompleted)done.complete();}
    try{
      ConsentInformation.instance.requestConsentInfoUpdate(ConsentRequestParameters(),(){
        if(done.isCompleted)return;
        ConsentForm.loadAndShowConsentFormIfRequired((error){if(error!=null)status='Consent form unavailable';finish();});
      },(error){status='Consent update unavailable';finish();});
      await done.future.timeout(const Duration(seconds:60));
      await _refreshConsent();
    }catch(_){allowed=false;status='Unable to enable test ads';}finally{finish();busy=false;notifyListeners();}
  }
  Future<void> privacy()async{
    if(busy||!ready)return;busy=true;allowed=false;notifyListeners();
    final done=Completer<void>();
    try{await ConsentForm.showPrivacyOptionsForm((error){if(!done.isCompleted){if(error!=null)status='Privacy options unavailable';done.complete();}});await done.future.timeout(const Duration(seconds:60));await _refreshConsent();}
    catch(_){allowed=false;status='Privacy options unavailable';}finally{busy=false;notifyListeners();}
  }
  Future<void> redeem(int cost)async{
    if(!ready||busy||active)return;
    busy=true;notifyListeners();try{await _save(balance.redeem(cost,DateTime.now()));status='VIP activated';}catch(_){status='Unable to activate VIP';}finally{busy=false;notifyListeners();}
  }
  Future<void> watchReward()async{
    if(!canShow||busy||balance.points>=5)return;
    busy=true;status='Loading test ad';notifyListeners();
    final loaded=Completer<RewardedAd?>();
    RewardedAd? ad;
    try{
      await RewardedAd.load(adUnitId:testRewardId,request:const AdRequest(),rewardedAdLoadCallback:RewardedAdLoadCallback(onAdLoaded:(a){if(loaded.isCompleted){a.dispose();}else{loaded.complete(a);}},onAdFailedToLoad:(_){if(!loaded.isCompleted)loaded.complete(null);}));
      ad=await loaded.future.timeout(const Duration(seconds:35),onTimeout:(){if(!loaded.isCompleted)loaded.complete(null);return null;});
      if(ad==null){status='No test ad available. Try again later.';return;}
      final closed=Completer<void>();bool earned=false;
      ad.fullScreenContentCallback=FullScreenContentCallback<RewardedAd>(onAdDismissedFullScreenContent:(_){if(!closed.isCompleted)closed.complete();},onAdFailedToShowFullScreenContent:(_,__){if(!closed.isCompleted)closed.complete();});
      await ad.show(onUserEarnedReward:(_,reward){if(reward.amount>0)earned=true;});
      await closed.future;
      if(earned){await _save(balance.earn());status='1 VIP point earned';}else{status='No reward earned';}
    }catch(_){status='Ad or reward unavailable';}finally{ad?.dispose();busy=false;notifyListeners();}
  }
  Future<void> previewInterstitial()async{
    if(!canShow||busy)return;busy=true;status='Loading test ad';notifyListeners();
    final loaded=Completer<InterstitialAd?>();InterstitialAd? ad;
    try{await InterstitialAd.load(adUnitId:testInterstitialId,request:const AdRequest(),adLoadCallback:InterstitialAdLoadCallback(onAdLoaded:(a){if(loaded.isCompleted){a.dispose();}else{loaded.complete(a);}},onAdFailedToLoad:(_){if(!loaded.isCompleted)loaded.complete(null);}));
      ad=await loaded.future.timeout(const Duration(seconds:35),onTimeout:(){if(!loaded.isCompleted)loaded.complete(null);return null;});if(ad==null){status='No test ad available';return;}
      final closed=Completer<void>();ad.fullScreenContentCallback=FullScreenContentCallback<InterstitialAd>(onAdDismissedFullScreenContent:(_){if(!closed.isCompleted)closed.complete();},onAdFailedToShowFullScreenContent:(_,__){if(!closed.isCompleted)closed.complete();});await ad.show();await closed.future;status='Test preview closed';
    }catch(_){status='Test ad unavailable';}finally{ad?.dispose();busy=false;notifyListeners();}
  }
}
class VoidTestBanner extends StatelessWidget {
  const VoidTestBanner({super.key});
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:vipAds,builder:(_,__)=>vipAds.canShow?LayoutBuilder(builder:(_,constraints)=>constraints.maxWidth>=320?const _BannerSlot():const SizedBox.shrink()):const SizedBox.shrink());
}
class _BannerSlot extends StatefulWidget {
  const _BannerSlot();
  @override State<_BannerSlot> createState()=>_BannerSlotState();
}
class _BannerSlotState extends State<_BannerSlot>{
  BannerAd? ad;bool loaded=false;
  @override void initState(){super.initState();final banner=BannerAd(adUnitId:testBannerId,size:AdSize.banner,request:const AdRequest(),listener:BannerAdListener(onAdLoaded:(_){if(mounted)setState(()=>loaded=true);},onAdFailedToLoad:(a,_){if(ad==a){ad=null;}a.dispose();}));ad=banner;unawaited(banner.load());}
  @override void dispose(){ad?.dispose();super.dispose();}
  @override Widget build(BuildContext context){final a=ad;if(!loaded||a==null)return const SizedBox.shrink();return Padding(padding:const EdgeInsets.symmetric(vertical:20),child:Column(children:[const Text('TEST AD • إعلان اختباري'),const SizedBox(height:6),SizedBox(width:a.size.width.toDouble(),height:a.size.height.toDouble(),child:AdWidget(ad:a))]));}
}
