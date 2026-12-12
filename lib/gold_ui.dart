import 'package:flutter/material.dart';

const signatureGold = Color(0xffe1be61);
const signatureBlack = Color(0xff101010);

ThemeData voidTheme(Brightness brightness, String palette) {
  final dark = brightness == Brightness.dark;
  final seed = const {'violet': Color(0xff8b5cf6), 'ocean': Color(0xff0284c7), 'emerald': Color(0xff059669), 'amber': signatureGold, 'rose': Color(0xffe11d48)}[palette] ?? signatureGold;
  final gold = palette == 'amber';
  final surface = dark ? (gold ? const Color(0xff1b1a17) : Color.alphaBlend(seed.withValues(alpha:.08),const Color(0xff191a20))) : Colors.white;
  final background = dark ? signatureBlack : const Color(0xfff8f6f0);
  var colors = ColorScheme.fromSeed(seedColor:seed, brightness:brightness).copyWith(surface:surface);
  if (gold) {
    colors = colors.copyWith(primary:dark?signatureGold:const Color(0xff78540a),onPrimary:dark?const Color(0xff171308):Colors.white,secondary:dark?const Color(0xffd7bd81):const Color(0xff705b2a),onSurface:dark?const Color(0xfff4f1e8):const Color(0xff201b11),onSurfaceVariant:dark?const Color(0xffbfb9ab):const Color(0xff655e50));
  }
  return ThemeData(useMaterial3:true,colorScheme:colors,scaffoldBackgroundColor:background,cardTheme:CardThemeData(color:surface,elevation:0,margin:const EdgeInsets.symmetric(vertical:6),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:BorderSide(color:colors.primary.withValues(alpha:.22)))),inputDecorationTheme:InputDecorationTheme(border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))),filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(48,46),padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)))),outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(minimumSize:const Size(48,46),padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),side:BorderSide(color:colors.primary.withValues(alpha:.43)),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)))));
}

class GoldPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlight;
  const GoldPanel({super.key,required this.child,this.padding=const EdgeInsets.all(16),this.highlight=false});
  @override Widget build(BuildContext context){
    final s=Theme.of(context).colorScheme;
    final dark=s.brightness==Brightness.dark;
    return Container(padding:padding,decoration:BoxDecoration(borderRadius:BorderRadius.circular(highlight?24:17),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color.alphaBlend(s.primary.withValues(alpha:highlight ? (dark ? 0.12 : 0.06) : 0.035),s.surface),s.surface,Color.alphaBlend(s.primary.withValues(alpha:highlight ? 0.06 : 0.015),s.surface)]),border:Border.all(color:s.primary.withValues(alpha:highlight ? 0.72 : 0.24),width:highlight?1.4:1),boxShadow:highlight&&dark?[BoxShadow(color:s.primary.withValues(alpha:.12),blurRadius:24,spreadRadius:1)]:null),child:child);
  }
}

class StatusTag extends StatelessWidget {
  final String label;final IconData? icon;
  const StatusTag({super.key,required this.label,this.icon});
  @override Widget build(BuildContext context){
    final p=Theme.of(context).colorScheme.primary;
    return Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:p.withValues(alpha:.10),borderRadius:BorderRadius.circular(22),border:Border.all(color:p.withValues(alpha:.28))),child:Row(mainAxisSize:MainAxisSize.min,children:[if(icon!=null)...[Icon(icon,size:13,color:p),const SizedBox(width:4)],Flexible(child:Text(label,style:TextStyle(color:p,fontWeight:FontWeight.w700,fontSize:11)))]));
  }
}

class ExpiryRing extends StatelessWidget {
  final double progress;final String time,label;final double size;
  const ExpiryRing({super.key,required this.progress,required this.time,required this.label,this.size=100});
  @override Widget build(BuildContext context){
    final s=Theme.of(context).colorScheme;
    return Semantics(label:'$label $time',child:ExcludeSemantics(child:SizedBox(width:size,height:size,child:Stack(alignment:Alignment.center,children:[
      if(s.brightness==Brightness.dark)Container(width:size-10,height:size-10,decoration:BoxDecoration(shape:BoxShape.circle,boxShadow:[BoxShadow(color:s.primary.withValues(alpha:.12),blurRadius:17,spreadRadius:1)])),
      Positioned.fill(child:TweenAnimationBuilder<double>(tween:Tween<double>(end:progress.clamp(0.0,1.0).toDouble()),duration:const Duration(milliseconds:420),builder:(_,value,child)=>CircularProgressIndicator(value:value,strokeWidth:6,strokeCap:StrokeCap.round,backgroundColor:s.primary.withValues(alpha:.14),valueColor:AlwaysStoppedAnimation<Color>(s.primary)))),
      Padding(padding:const EdgeInsets.all(11),child:FittedBox(fit:BoxFit.scaleDown,child:Column(mainAxisSize:MainAxisSize.min,children:[Text(time,textDirection:TextDirection.ltr,style:TextStyle(color:s.primary,fontSize:25,fontWeight:FontWeight.w900)),Text(label,style:TextStyle(color:s.onSurfaceVariant,fontSize:11))])))
    ]))));
  }
}

class VoidNavigation extends StatelessWidget {
  final int selected;final ValueChanged<int> onSelected;final List<String> labels;
  const VoidNavigation({super.key,required this.selected,required this.onSelected,required this.labels});
  @override Widget build(BuildContext context){
    final s=Theme.of(context).colorScheme;
    const icons=[Icons.inbox_outlined,Icons.add_circle_outline,Icons.settings_outlined];
    return SafeArea(top:false,minimum:const EdgeInsets.fromLTRB(14,4,14,10),child:Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(color:s.surface,borderRadius:BorderRadius.circular(34),border:Border.all(color:s.primary.withValues(alpha:.25)),boxShadow:[BoxShadow(color:Colors.black.withValues(alpha:.17),blurRadius:14,offset:const Offset(0,5))]),child:Row(children:[for(var i=0;i<3;i++)Expanded(child:Semantics(button:true,selected:i==selected,child:Material(color:Colors.transparent,child:InkWell(borderRadius:BorderRadius.circular(28),onTap:()=>onSelected(i),child:AnimatedContainer(duration:const Duration(milliseconds:200),padding:const EdgeInsets.symmetric(vertical:8,horizontal:2),decoration:BoxDecoration(borderRadius:BorderRadius.circular(28),color:i==selected?s.primary.withValues(alpha:.16):Colors.transparent,border:Border.all(color:i==selected?s.primary.withValues(alpha:.4):Colors.transparent)),child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(icons[i],color:i==selected?s.primary:s.onSurfaceVariant,size:26),const SizedBox(height:3),Text(labels[i],textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(color:i==selected?s.primary:s.onSurfaceVariant,fontSize:11,fontWeight:i==selected?FontWeight.w700:FontWeight.w500))]))))))])));
  }
}
