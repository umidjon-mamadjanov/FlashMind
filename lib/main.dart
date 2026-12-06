import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const navy = Color(0xFF071A3D), cyan = Color(0xFF12BDEB);
void main() => runApp(const FlashMindApp());

class FlashMindApp extends StatelessWidget {
  const FlashMindApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    title: 'FlashMind', debugShowCheckedModeBanner: false, themeMode: ThemeMode.system,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: navy), scaffoldBackgroundColor: const Color(0xFFF5F7FB)),
    darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: cyan, brightness: Brightness.dark), scaffoldBackgroundColor: const Color(0xFF091326)),
    home: const HomePage());
}

class FlashCard {
  String front, back;
  int known, reviews, intervalDays;
  double easeFactor;
  DateTime? dueAt;
  FlashCard(this.front, this.back, {this.known=0, this.reviews=0, this.intervalDays=0, this.easeFactor=2.5, this.dueAt});
  bool get isDue => dueAt == null || !dueAt!.isAfter(DateTime.now());
  void review(bool remembered) {
    reviews++;
    if (!remembered) {
      known = 0;
      intervalDays = 0;
      easeFactor = (easeFactor - 0.2).clamp(1.3, 3.0).toDouble();
      dueAt = DateTime.now().add(const Duration(minutes: 10));
    } else {
      known++;
      intervalDays = intervalDays == 0 ? 1 : intervalDays == 1 ? 3 : (intervalDays * easeFactor).round();
      easeFactor = (easeFactor + 0.05).clamp(1.3, 3.0).toDouble();
      dueAt = DateTime.now().add(Duration(days: intervalDays));
    }
  }
  Map<String,dynamic> toJson()=>{'front':front,'back':back,'known':known,'reviews':reviews,'intervalDays':intervalDays,'easeFactor':easeFactor,'dueAt':dueAt?.millisecondsSinceEpoch};
  factory FlashCard.fromJson(Map<String,dynamic> j)=>FlashCard(
    j['front']??'', j['back']??'', known:j['known']??0, reviews:j['reviews']??0,
    intervalDays:j['intervalDays']??0, easeFactor:(j['easeFactor']??2.5).toDouble(),
    dueAt:j['dueAt']==null?null:DateTime.fromMillisecondsSinceEpoch(j['dueAt'])
  );
}
class Deck {
  String name; List<FlashCard> cards;
  Deck(this.name,[List<FlashCard>? cards]):cards=cards??[];
  Map<String,dynamic> toJson()=>{'name':name,'cards':cards.map((c)=>c.toJson()).toList()};
  factory Deck.fromJson(Map<String,dynamic> j)=>Deck(j['name']??'Untitled',(j['cards'] as List? ?? []).map((e)=>FlashCard.fromJson(Map<String,dynamic>.from(e))).toList());
}
class LocalStore {
  static Future<List<Deck>> load() async {
    final p=await SharedPreferences.getInstance(), raw=p.getString('flashmind_decks');
    if(raw==null)return [];
    try{return (jsonDecode(raw) as List).map((e)=>Deck.fromJson(Map<String,dynamic>.from(e))).toList();}catch(_){return [];}
  }
  static Future<void> save(List<Deck> ds) async {
    final p=await SharedPreferences.getInstance();
    await p.setString('flashmind_decks',jsonEncode(ds.map((d)=>d.toJson()).toList()));
  }
}

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState()=>_HomePageState(); }
class _HomePageState extends State<HomePage> {
  List<Deck> decks=[]; bool loading=true; String query='';
  int get total=>decks.fold(0,(n,d)=>n+d.cards.length);
  int get learned=>decks.fold(0,(n,d)=>n+d.cards.where((c)=>c.known>0).length);
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {decks=await LocalStore.load();if(mounted)setState(()=>loading=false);}
  Future<void> _save()=>LocalStore.save(decks);
  Future<void> _newDeck() async {
    final c=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(x)=>AlertDialog(title:const Text('New deck'),content:TextField(controller:c,autofocus:true,decoration:const InputDecoration(labelText:'Deck name')),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(x,true),child:const Text('Create'))]));
    if(ok==true&&c.text.trim().isNotEmpty){setState(()=>decks.add(Deck(c.text.trim())));await _save();}
  }
  Future<void> _open(Deck d) async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>DeckPage(deck:d,onChanged:(){setState((){});_save();})));if(mounted){setState((){});await _save();}}
  Future<void> _deleteDeck(Deck deck) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded, size: 30),
        title: const Text('Delete deck?'),
        content: Text('Delete "${deck.name}" and all ${deck.cards.length} flashcards inside it? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete deck'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() => decks.remove(deck));
      await _save();
    }
  }
  @override Widget build(BuildContext context){
    final dark=Theme.of(context).brightness==Brightness.dark;
    return Scaffold(appBar:AppBar(title:const Row(children:[Icon(Icons.psychology_alt_rounded,color:cyan,size:30),SizedBox(width:9),Text('FlashMind',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:-.5))]),actions:[IconButton(onPressed:()=>showAboutDialog(context:context,applicationName:'FlashMind',applicationVersion:'1.0.0',children:const [Text('Learn smarter. Remember longer.')]),icon:const Icon(Icons.info_outline))]),
      floatingActionButton:FloatingActionButton.extended(onPressed:_newDeck,icon:const Icon(Icons.add),label:const Text('New deck')),
      body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.fromLTRB(18,12,18,100),children:[
        Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(26)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('LEARN A LITTLE.\nREMEMBER A LOT.',style:TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w900,height:1.15)),const SizedBox(height:8),const Text('Your knowledge, organized.',style:TextStyle(color:Color(0xFFCAD6EA))),const SizedBox(height:22),
          Row(children:[_metric('DECKS','${decks.length}'),const SizedBox(width:28),_metric('CARDS','$total'),const SizedBox(width:28),_metric('LEARNED','$learned')]) ])),
        const SizedBox(height:22),\n        TextField( onChanged:(v)=>setState(()=>query=v), decoration:InputDecoration(hintText:'Search your decks',prefixIcon:const Icon(Icons.search_rounded),filled:true,fillColor:dark?const Color(0xFF14223A):Colors.white,contentPadding:const EdgeInsets.symmetric(vertical:14),border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none))),\n        const SizedBox(height:22),Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[const Text('Your library',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),Text('${decks.where((d)=>d.name.toLowerCase().contains(query.toLowerCase())).length} decks')]),const SizedBox(height:12),
        if(decks.isEmpty)Container(padding:const EdgeInsets.all(28),decoration:BoxDecoration(color:dark?const Color(0xFF14223A):Colors.white,borderRadius:BorderRadius.circular(22)),child:Column(children:[const Icon(Icons.style_outlined,size:42,color:cyan),const SizedBox(height:12),const Text('No decks yet',style:TextStyle(fontWeight:FontWeight.w700,fontSize:17)),const SizedBox(height:5),const Text('Create your first deck and add a few cards.',textAlign:TextAlign.center),const SizedBox(height:14),FilledButton.icon(onPressed:_newDeck,icon:const Icon(Icons.add),label:const Text('Create deck'))]))
        else if(decks.where((d)=>d.name.toLowerCase().contains(query.toLowerCase())).isEmpty) Container(padding:const EdgeInsets.all(24),child:const Center(child:Text('No matching decks found.'))),\n        else ...decks.where((d)=>d.name.toLowerCase().contains(query.toLowerCase())).map((d) {
          final learnedInDeck = d.cards.where((c) => c.known > 0).length;
          final progress = d.cards.isEmpty ? 0.0 : learnedInDeck / d.cards.length;
          return Card(
            elevation: 0,
            color: dark ? const Color(0xFF14223A) : Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _open(d),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                child: Row(children: [
                  const CircleAvatar(
                    radius: 23,
                    backgroundColor: Color(0x2212BDEB),
                    child: Icon(Icons.style_rounded, color: cyan),
                  ),
                  const SizedBox(width: 13),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text('${d.cards.length} cards  •  $learnedInDeck learned',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 9),
                    ClipRRect(borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: progress, minHeight: 5)),
                  ])),
                  IconButton(
                    tooltip: 'Deck options',
                    onPressed: () => _deleteDeck(d),
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const Icon(Icons.chevron_right_rounded),
                  const SizedBox(width: 4),
                ]),
              ),
            ),
          );
        })
      ]));
  }
  Widget _metric(String l,String v)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(v,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w800)),Text(l,style:const TextStyle(color:Color(0xFFB8C8E1),fontSize:10,letterSpacing:1.1,fontWeight:FontWeight.w700))]);
}

class DeckPage extends StatefulWidget {
  final Deck deck; final VoidCallback onChanged;
  const DeckPage({super.key,required this.deck,required this.onChanged});
  @override State<DeckPage> createState()=>_DeckPageState();
}
class _DeckPageState extends State<DeckPage>{
  Future<void> _add() async {
    final f=TextEditingController(),b=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(x)=>AlertDialog(title:const Text('Add flashcard'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:f,decoration:const InputDecoration(labelText:'Front / Question')),const SizedBox(height:10),TextField(controller:b,maxLines:3,decoration:const InputDecoration(labelText:'Back / Answer'))]),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(x,true),child:const Text('Save'))]));
    if(ok==true&&f.text.trim().isNotEmpty&&b.text.trim().isNotEmpty){setState(()=>widget.deck.cards.add(FlashCard(f.text.trim(),b.text.trim())));widget.onChanged();}
  }
  void _study() {
    final due = widget.deck.cards.where((c) => c.isDue).toList();
    if (due.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No cards due right now. Come back later.')));
      return;
    }
    Navigator.push(context,MaterialPageRoute(builder:(_)=>StudyPage(cards:due,onChanged:(){setState((){});widget.onChanged();}))).then((_){setState((){});widget.onChanged();});
  }
  Future<void> _editCard(FlashCard card) async {
    final front = TextEditingController(text: card.front);
    final back = TextEditingController(text: card.back);
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Edit flashcard'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: front, decoration: const InputDecoration(labelText: 'Front / Question')),
        const SizedBox(height: 10),
        TextField(controller: back, maxLines: 3, decoration: const InputDecoration(labelText: 'Back / Answer')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
      ],
    ));
    if (ok == true && front.text.trim().isNotEmpty && back.text.trim().isNotEmpty) {
      setState(() { card.front = front.text.trim(); card.back = back.text.trim(); });
      widget.onChanged();
    }
  }
  Future<void> _deleteCard(FlashCard card) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete flashcard?'),
      content: Text('Delete "${card.front}"? This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (ok == true) {
      setState(() => widget.deck.cards.remove(card));
      widget.onChanged();
    }
  }

  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.deck.name),actions:[IconButton(onPressed:_add,icon:const Icon(Icons.add))]),floatingActionButton:FloatingActionButton.extended(onPressed:_add,icon:const Icon(Icons.add),label:const Text('Add card')),body:ListView(padding:const EdgeInsets.all(18),children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${widget.deck.cards.length} flashcards',style:const TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text('${widget.deck.cards.where((c)=>c.known>0).length} learned • ${widget.deck.cards.where((c)=>c.isDue).length} due',style:const TextStyle(color:Color(0xFFCAD6EA))),const SizedBox(height:18),FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:cyan,foregroundColor:navy),onPressed:widget.deck.cards.isEmpty?null:_study,icon:const Icon(Icons.play_arrow),label:const Text('Start learning'))])),
    const SizedBox(height:18),if(widget.deck.cards.isEmpty)const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('No cards in this deck yet.'))),
    ...widget.deck.cards.asMap().entries.map((e)=>Card(elevation:0,child:ListTile(
      title:Text(e.value.front,maxLines:2,overflow:TextOverflow.ellipsis),
      subtitle:Text(e.value.back,maxLines:1,overflow:TextOverflow.ellipsis),
      leading:CircleAvatar(child:Text('${e.key+1}')),
      trailing:PopupMenuButton<String>(
        onSelected:(value){if(value=='edit')_editCard(e.value);if(value=='delete')_deleteCard(e.value);},
        itemBuilder:(_)=>const [
          PopupMenuItem(value:'edit',child:ListTile(leading:Icon(Icons.edit_outlined),title:Text('Edit'))),
          PopupMenuItem(value:'delete',child:ListTile(leading:Icon(Icons.delete_outline),title:Text('Delete'))),
        ],
      ),
    )))
  ]));
}

class StudyPage extends StatefulWidget {
  final List<FlashCard> cards; final VoidCallback onChanged;
  const StudyPage({super.key,required this.cards,required this.onChanged});
  @override State<StudyPage> createState()=>_StudyPageState();
}
class _StudyPageState extends State<StudyPage>{
  int index=0;bool reveal=false;List<FlashCard> get cards=>widget.cards;
  @override Widget build(BuildContext context){
    if(cards.isEmpty)return const Scaffold(body:Center(child:Text('No cards to study.')));
    final c=cards[index];
    return Scaffold(appBar:AppBar(title:const Text('Study session'),centerTitle:true),body:Padding(padding:const EdgeInsets.all(22),child:Column(children:[
      const SizedBox(height:12),LinearProgressIndicator(value:(index+1)/cards.length,minHeight:7,borderRadius:BorderRadius.circular(10)),const SizedBox(height:10),
      Text('CARD ${index+1} OF ${cards.length}',style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:11,letterSpacing:1.4,fontWeight:FontWeight.w700)),
      Expanded(child:Center(child:GestureDetector(onTap:()=>setState(()=>reveal=!reveal),child:AnimatedSwitcher(duration:const Duration(milliseconds:220),child:Container(key:ValueKey(reveal),width:double.infinity,constraints:const BoxConstraints(minHeight:290),padding:const EdgeInsets.all(28),decoration:BoxDecoration(color:reveal?const Color(0xFFE8F8F4):navy,borderRadius:BorderRadius.circular(30),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.08),blurRadius:24,offset:const Offset(0,10))]),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Text(reveal?'ANSWER':'QUESTION',style:TextStyle(color:reveal?const Color(0xFF17765B):const Color(0xFF8EA7CC),fontWeight:FontWeight.w800,letterSpacing:2)),const SizedBox(height:24),
        Text(reveal?c.back:c.front,textAlign:TextAlign.center,style:TextStyle(color:reveal?const Color(0xFF123D35):Colors.white,fontSize:27,fontWeight:FontWeight.w800)),const SizedBox(height:30),
        Text(reveal?'Tap to see question':'Tap card to reveal answer',style:TextStyle(color:reveal?const Color(0xFF47766D):const Color(0xFFB8C8E1),fontSize:12))
      ])))))),
      if(reveal)Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()=>_rate(false),icon:const Icon(Icons.refresh),label:const Text('Again'))),const SizedBox(width:12),Expanded(child:FilledButton.icon(onPressed:()=>_rate(true),icon:const Icon(Icons.check),label:const Text('Know it')))]) else const Text('Try to recall the answer before revealing it.',textAlign:TextAlign.center),
      const SizedBox(height:18)
    ])));
  }
  void _rate(bool known){final c=cards[index];c.review(known);widget.onChanged();if(index<cards.length-1){setState(() { index++; reveal = false; });}else{showDialog(context:context,builder:(x)=>AlertDialog(title:const Text('Session complete'),content:Text('You reviewed ${cards.length} cards.'),actions:[FilledButton(onPressed:(){Navigator.pop(x);Navigator.pop(context);},child:const Text('Done'))]));}}
}
