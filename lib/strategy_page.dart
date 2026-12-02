import 'package:flutter/material.dart';
import 'backtest_page.dart';
import 'engine/cfg.dart';
import 'l10n.dart';

String _t(String ar, String fr, String en) {
  final l = langNotifier.value;
  return l == 'ar' ? ar : (l == 'fr' ? fr : en);
}

const _card = Color(0xFF0A1A3F);
const _line = Color(0xFF1F4FB5);
const _blue = Color(0xFF2E7BFF);
const _amber = Color(0xFFFFB020);

class StrategyPage extends StatefulWidget {
  const StrategyPage({super.key});
  @override
  State<StrategyPage> createState() => _StrategyPageState();
}

class _StrategyPageState extends State<StrategyPage> {
  void _r() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    langNotifier.addListener(_r);
    Cfg.load().then((_) => _r());
  }

  @override
  void dispose() {
    langNotifier.removeListener(_r);
    super.dispose();
  }

  void _msg(String t) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _toggle(String key, bool v) async {
    final before = Cfg.get(key);
    Cfg.set(key, v ? '1' : '0');
    if (!Cfg.anyOn) {
      Cfg.set(key, before);
      _msg(_t('يجب إبقاء عنصر واحد على الأقل مفعّلاً', 'Gardez au moins un élément actif',
          'Keep at least one element enabled'));
      return;
    }
    await Cfg.save();
    _r();
  }

  Future<void> _toggleTf(String t, bool v) async {
    final cur = List<String>.from(Cfg.tfs);
    if (v) {
      if (!cur.contains(t)) cur.add(t);
    } else {
      cur.remove(t);
    }
    if (cur.isEmpty) {
      _msg(_t('اختر فريماً واحداً على الأقل', 'Choisissez au moins un cadre',
          'Choose at least one timeframe'));
      return;
    }
    Cfg.set('tfs', cur.join(','));
    await Cfg.save();
    _r();
  }

  Widget _box(String title, IconData icon, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _line.withOpacity(0.7)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: _blue, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 8),
          ...children,
        ]),
      );

  Widget _sw(String key, bool value, String title, String sub) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: (v) => _toggle(key, v),
      title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.white54)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('الاستراتيجية الحالية', 'Stratégie actuelle', 'Current strategy')),
        backgroundColor: const Color(0xFF071230),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(_t('الحالية', 'Actuelle', 'Current'), Icons.tune, [
            Text(Cfg.summary(), style: const TextStyle(fontSize: 13)),
          ]),
          _box(_t('قوالب جاهزة', 'Modèles', 'Presets'), Icons.auto_awesome, [
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    Cfg.presetOriginal();
                    await Cfg.save();
                    _r();
                  },
                  child: Text(_t('الأصلية (الكل)', 'Originale (tout)', 'Original (all)')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    Cfg.presetEmaRsi();
                    await Cfg.save();
                    _r();
                  },
                  child: const Text('EMA + RSI • M5'),
                ),
              ),
            ]),
          ]),
          _box(_t('المؤشرات العاملة', 'Éléments actifs', 'Active elements'), Icons.functions, [
            _sw('useEma', Cfg.useEma, 'EMA ${Cfg.ema1}/${Cfg.ema2}',
                _t('يحدد الاتجاه', 'Donne la direction', 'Sets the direction')),
            _sw('useRsi', Cfg.useRsi, 'RSI ${Cfg.rsiP}',
                _t('الزخم: يؤكد الاتجاه', 'Élan : confirme la direction', 'Momentum: confirms direction')),
            _sw('useAdx', Cfg.useAdx, 'ADX ${Cfg.adxP}',
                _t('يستبعد السوق العرضي', 'Écarte le marché sans tendance', 'Filters out sideways markets')),
            _sw('useSt', Cfg.useSt, 'SuperTrend ${Cfg.stP}×${Cfg.stM}',
                _t('اتجاه إضافي', 'Tendance supplémentaire', 'Extra trend filter')),
            _sw('useCandle', Cfg.useCandle, _t('أنماط الشموع', 'Motifs de bougies', 'Candle patterns'),
                _t('شمعة تأكيد مغلقة قوية', 'Bougie de confirmation clôturée', 'Closed confirmation candle')),
            _sw('useSr', Cfg.useSr, _t('الدعم والمقاومة', 'Support et résistance', 'Support & resistance'),
                _t('المستويات وإعادة الاختبار والرفض', 'Niveaux, retest, rejet', 'Levels, retest, rejection')),
          ]),
          const _IndCfgCard(),
          _box(_t('الفريمات', 'Cadres', 'Timeframes'), Icons.timeline, [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: Cfg.autoTf,
              onChanged: (v) async {
                Cfg.set('autoTf', v ? '1' : '0');
                await Cfg.save();
                _r();
              },
              title: Text(
                  _t('تلقائي حسب مدة الصفقة', 'Automatique selon la durée', 'Automatic by trade duration'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              subtitle: Text(
                  _t('الجدول الأصلي: 1-2 د: M1+M5 • 3-5 د: +M15 • 6-9 د: M5+M15 • 10-15 د: M5+M15+M30',
                      "Tableau d'origine : 1-2 min M1+M5 • 3-5 min +M15 • 6-9 min M5+M15 • 10-15 min M5+M15+M30",
                      'Original table: 1-2 min M1+M5 • 3-5 min +M15 • 6-9 min M5+M15 • 10-15 min M5+M15+M30'),
                  style: const TextStyle(fontSize: 11, color: Colors.white54)),
            ),
            if (Cfg.autoTf) ...[
              const SizedBox(height: 4),
              Text(
                  _t('للمدد الأقصر من دقيقة (5 و10 و15 و30 ثانية): عطّل «تلقائي» واختر فريم ثوانٍ يدوياً.',
                      "Pour les durées sous 1 min (5, 10, 15, 30 s) : désactivez « Automatique » et choisissez un cadre en secondes.",
                      'For durations under 1 minute (5, 10, 15, 30 s): turn off Automatic and pick a seconds timeframe.'),
                  style: const TextStyle(fontSize: 12, color: _amber)),
            ],
            if (!Cfg.autoTf) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final t in Cfg.allTfs)
                  FilterChip(
                    label: Text('$t • ${durText(Cfg.tfSeconds(t))}'),
                    selected: Cfg.tfs.contains(t),
                    onSelected: (v) => _toggleTf(t, v),
                  ),
              ]),
              const SizedBox(height: 6),
              Text(
                  _t('أصغر فريم تختاره هو فريم الدخول والتأكيد، والأكبر منه للتوافق. ومدة الصفقة مستقلة عنها، وتختارها من الرئيسية. فريمات الثواني للتحليل اليدوي فقط، ولا يدعمها الاختبار التاريخي.',
                      "Le plus petit cadre choisi sert à l'entrée et à la confirmation, les plus grands à la concordance. La durée du trade est indépendante. Les cadres en secondes sont pour l'analyse manuelle uniquement, sans test historique.",
                      'The smallest chosen timeframe is the entry/confirmation frame, larger ones are for agreement. Trade duration is independent. Seconds timeframes are for manual analysis only, with no backtest.'),
                  style: const TextStyle(fontSize: 12, color: Colors.white54)),
            ],
          ]),
          _box(_t('تنبيه', 'Attention', 'Warning'), Icons.warning_amber, [
            Text(
                _t('إيقاف عناصر يزيل شروط منع كانت تحميك، فتزيد الإشارات ولا تتحسن جودتها بالضرورة. جرّب أي استراتيجية بالاختبار التاريخي قبل الاعتماد عليها.',
                    "Désactiver des éléments retire des protections : plus de signaux, pas forcément de meilleurs. Testez avec le test historique avant d'utiliser.",
                    'Disabling elements removes protections: more signals, not necessarily better ones. Test with the backtest before relying on it.'),
                style: const TextStyle(fontSize: 13, color: _amber)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const BacktestPage())),
                style: ElevatedButton.styleFrom(
                    backgroundColor: _blue, foregroundColor: Colors.white),
                icon: const Icon(Icons.science),
                label: Text(_t('اختبر هذه الاستراتيجية', 'Tester cette stratégie', 'Test this strategy')),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// حقول إعدادات مؤشرات الاستراتيجية الحالية (انتقلت من صفحة الإعدادات).
class _IndCfgCard extends StatefulWidget {
  const _IndCfgCard();
  @override
  State<_IndCfgCard> createState() => _IndCfgCardState();
}

class _IndCfgCardState extends State<_IndCfgCard> {
  static const fields = <List<String>>[
    ['ema1', 'EMA السريع', 'EMA rapide', 'Fast EMA'],
    ['ema2', 'EMA البطيء', 'EMA lente', 'Slow EMA'],
    ['rsiP', 'فترة RSI', 'Période RSI', 'RSI period'],
    ['rsiUp', 'RSI للصعود (أكبر من)', 'RSI haussier (>)', 'RSI up (>)'],
    ['rsiDown', 'RSI للهبوط (أقل من)', 'RSI baissier (<)', 'RSI down (<)'],
    ['adxP', 'فترة ADX', 'Période ADX', 'ADX period'],
    ['adxMin', 'حد ADX الأدنى (أكبر من)', 'ADX minimum (>)', 'ADX minimum (>)'],
    ['stP', 'فترة ATR في SuperTrend', 'Période ATR SuperTrend', 'SuperTrend ATR period'],
    ['stM', 'مضاعف SuperTrend', 'Multiplicateur SuperTrend', 'SuperTrend multiplier'],
    ['atrP', 'فترة ATR', 'Période ATR', 'ATR period'],
    ['minScore', 'أدنى تقييم للإشارة (من 10)', 'Score minimum (sur 10)', 'Minimum score (of 10)'],
  ];

  final Map<String, TextEditingController> _c = {
    for (final f in fields) f[0]: TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    await Cfg.load();
    _fill();
  }

  void _fill() {
    for (final f in fields) {
      _c[f[0]]!.text = Cfg.get(f[0]);
    }
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    for (final f in fields) {
      Cfg.set(f[0], _c[f[0]]!.text);
    }
    await Cfg.save();
    _fill();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('تم حفظ إعدادات المؤشرات', 'Réglages enregistrés', 'Settings saved'))));
  }

  Future<void> _reset() async {
    await Cfg.reset();
    _fill();
  }

  @override
  Widget build(BuildContext context) {
    final l = langNotifier.value;
    final idx = l == 'ar' ? 1 : (l == 'fr' ? 2 : 3);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line.withOpacity(0.7)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.tune, color: _blue, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_t('إعدادات المؤشرات', 'Réglages des indicateurs', 'Indicator settings'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
            _t('القيم الافتراضية هي المواصفات الأصلية. غيّرها بحذر، وأعد الاختبار التاريخي بعد أي تغيير.',
                "Les valeurs par défaut sont les spécifications d'origine. Modifiez avec prudence et relancez le test historique.",
                'Defaults are the original specification. Change with care and re-run the backtest after any change.'),
            style: const TextStyle(fontSize: 12, color: Colors.white60)),
        const SizedBox(height: 8),
        for (final f in fields)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(f[idx], style: const TextStyle(fontSize: 14))),
              SizedBox(
                width: 90,
                child: TextField(
                  controller: _c[f[0]],
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white),
              child: Text(_t('حفظ', 'Enregistrer', 'Save')),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: _reset,
              child: Text(_t('استرجاع الافتراضي', 'Valeurs par défaut', 'Reset defaults')),
            ),
          ),
        ]),
      ]),
    );
  }
}
