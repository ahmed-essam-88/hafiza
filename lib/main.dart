import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF7C5CFF);
const _gaps = [1, 2, 4, 8, 16, 30];

void main() => runApp(const HafizaApp());

class HafizaApp extends StatelessWidget {
  const HafizaApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class CardItem {
  CardItem(this.q, this.a, {this.box = 1, this.due = 0});
  String q;
  String a;
  int box;
  int due;
  Map<String, dynamic> toJson() => {'q': q, 'a': a, 'b': box, 'd': due};
  static CardItem from(Map<String, dynamic> m) =>
      CardItem(m['q'] as String, m['a'] as String, box: m['b'] as int, due: m['d'] as int);
}

int dayNum() => DateTime.now().millisecondsSinceEpoch ~/ 86400000;

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<CardItem> cards = [];
  int? showing; // index in queue of the answer being shown
  bool answerUp = false;
  final q = TextEditingController();
  final a = TextEditingController();
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('hafiza.cards');
    setState(() {
      ar = p.getBool('hafiza.ar') ?? false;
      cards = raw == null
          ? <CardItem>[]
          : (jsonDecode(raw) as List).map((e) => CardItem.from(e as Map<String, dynamic>)).toList();
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('hafiza.cards', jsonEncode(cards.map((e) => e.toJson()).toList()));
  }

  List<CardItem> get due => cards.where((c) => c.due <= dayNum()).toList();

  void _grade(bool good) {
    final list = due;
    if (list.isEmpty) return;
    final c = list.first;
    setState(() {
      if (good) {
        c.box = min(c.box + 1, _gaps.length);
        c.due = dayNum() + _gaps[c.box - 1];
      } else {
        c.box = 1;
        c.due = dayNum();
      }
      answerUp = false;
    });
    _save();
  }

  void _addCard() {
    if (q.text.trim().isEmpty || a.text.trim().isEmpty) return;
    setState(() {
      cards.add(CardItem(q.text.trim(), a.text.trim(), due: dayNum()));
      q.clear();
      a.clear();
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final list = due;
    final mastered = cards.where((c) => c.box >= 5).length;

    return Screen(
      title: 'HAFIZA',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('hafiza.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('Repeat it until it sticks.', 'كرّرها لحد ما تثبت.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('Cards come back at longer gaps each time you get them right: 1, 2, 4, 8, 16 then 30 days.',
                  'الكارت بيرجع بعد فترة أطول كل مرة تعرفها: ١، ٢، ٤، ٨، ١٦ وبعدين ٣٠ يوم.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _stat(s.t('Due now', 'مستحق الآن'), '${list.length}')),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Cards', 'الكروت'), '${cards.length}')),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Mastered', 'متقنة'), '$mastered')),
          ]),
          const SizedBox(height: 18),
          if (cards.isEmpty)
            Panel(
              child: Column(children: [
                Text(s.t('Add your first card below.', 'ضيف أول كارت تحت.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8))),
              ]),
            )
          else if (list.isEmpty)
            Panel(
              accent: _accent,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Label(s.t('Done for today', 'خلصت النهاردة'), accent: _accent),
                const SizedBox(height: 8),
                Text(s.t('Every card is scheduled for a later day. Come back tomorrow.',
                        'كل الكروت متجدولة ليوم جاي. ارجع بكرة.'),
                    style: const TextStyle(height: 1.5)),
              ]),
            )
          else
            Panel(
              accent: _accent,
              pad: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Label(s.t('Card 1 of ${list.length} due', 'كارت ١ من ${list.length} مستحق'), accent: _accent),
                const SizedBox(height: 14),
                Text(list.first.q, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.4)),
                const SizedBox(height: 14),
                if (answerUp) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: _accent.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _accent.withOpacity(0.35))),
                    child: Text(list.first.a, style: const TextStyle(fontSize: 16, height: 1.5)),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(
                        child: Solid(
                            label: s.t('Again', 'تاني'),
                            accent: const Color(0xFF334155),
                            onTap: () => _grade(false))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Solid(label: s.t('Got it', 'عرفتها'), accent: _accent, onTap: () => _grade(true))),
                  ]),
                ] else
                  Solid(
                      label: s.t('Show answer', 'اظهر الإجابة'),
                      accent: _accent,
                      onTap: () => setState(() => answerUp = true)),
              ]),
            ),
          const SizedBox(height: 20),
          Label(s.t('New card', 'كارت جديد')),
          const SizedBox(height: 10),
          Panel(
            child: Column(children: [
              TextField(controller: q, decoration: InputDecoration(labelText: s.t('Question', 'السؤال'))),
              const SizedBox(height: 10),
              TextField(
                  controller: a,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: s.t('Answer', 'الإجابة'))),
              const SizedBox(height: 12),
              Solid(label: s.t('Add card', 'ضيف الكارت'), accent: _accent, icon: Icons.add, onTap: _addCard),
            ]),
          ),
          if (cards.isNotEmpty) ...[
            const SizedBox(height: 20),
            Label(s.t('All cards', 'كل الكروت')),
            const SizedBox(height: 10),
            ...cards.asMap().entries.map((e) {
              final c = e.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.q, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        SizedBox(width: 120, child: Bar(value: c.box / _gaps.length, accent: _accent, height: 5)),
                      ]),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFF6E778C)),
                      onPressed: () {
                        setState(() => cards.removeAt(e.key));
                        _save();
                      },
                    ),
                  ]),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Panel(
        pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF8C96AE))),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        ]),
      );
}
