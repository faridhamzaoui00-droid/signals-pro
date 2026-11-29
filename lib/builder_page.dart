import 'package:flutter/material.dart';
import 'engine/cfg.dart';
import 'ind/cond.dart';
import 'ind/custom_store.dart';
import 'ind/ind_lib.dart';
import 'l10n.dart';
import 'pair_sheet.dart';
import 'selection_store.dart';

String _t(String ar, String fr, String en) {
  final l = langNotifier.value;
  return l == 'ar' ? ar : (l == 'fr' ? fr : en);
}

const _card = Color(0xFF0A1A3F);
const _line = Color(0xFF1F4FB5);
const _blue = Color(0xFF2E7BFF);
const _green = Color(0xFF2BE86F);
const _red = Color(0xFFFF4B5C);
const _amber = Color(0xFFFFB020);

/// مراجع المؤشر المتاحة للشروط: price.* ومخرجات كل مؤشر مضاف.
const _outs = <String, List<String>>{
  'sma': ['value'],
  'ema': ['value'],
  'wma': ['value'],
  'rsi': ['value'],
  'atr': ['value'],
  'macd': ['macd', 'signal', 'hist'],
  'stochastic': ['k', 'd'],
  'bollinger': ['mid', 'upper', 'lower', 'pctb', 'bw'],
};

class BuilderPage extends StatefulWidget {
  final CustomStrategy? initial;
  const BuilderPage({super.key, this.initial});
  @override
  State<BuilderPage> createState() => _BuilderPageState();
}

class _BuilderPageState extends State<BuilderPage> {
  late CustomStrategy s;
  final _name = TextEditingController();
  final _desc = TextEditingController();
  List<String> errors = [];

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      s = CustomStrategy.fromJson(widget.initial!.toJson());
    } else {
      s = CustomStrategy(
        id: CustomStore.newId(),
        name: '',
        def: StrategyDef('', [], Group('AND'), Group('AND')),
      );
    }
    _name.text = s.name;
    _desc.text = s.desc;
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  List<String> get _refs {
    final r = <String>['price.open', 'price.high', 'price.low', 'price.close'];
    for (final u in s.def.inds) {
      for (final o in (_outs[u.id] ?? const <String>[])) {
        r.add('${u.key}.$o');
      }
    }
    return r;
  }

  String _newKey(String id) {
    var i = 1;
    while (s.def.inds.any((u) => u.key == '$id$i')) {
      i++;
    }
    return '$id$i';
  }

  Future<void> _addInd() async {
    final d = await showModalBottomSheet<IndDef>(
      context: context,
      backgroundColor: _card,
      builder: (_) => ListView(children: [
        for (final d in kIndicatorLib)
          ListTile(
            title: Text(d.name),
            subtitle: Text('${d.category} • ${d.desc}'),
            onTap: () => Navigator.pop(context, d),
          ),
      ]),
    );
    if (d == null) return;
    setState(() => s.def.inds.add(IndUse(_newKey(d.id), d.id, Map<String, num>.from(d.params))));
  }

  Future<void> _editParam(IndUse u, String k) async {
    final c = TextEditingController(text: '${u.params[k]}');
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _card,
        title: Text('${u.key} • $k'),
        content: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(_t('إلغاء', 'Annuler', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, c.text), child: Text(_t('موافق', 'OK', 'OK'))),
        ],
      ),
    );
    final n = num.tryParse((v ?? '').trim().replaceAll(',', '.'));
    if (n != null && n > 0) setState(() => u.params[k] = n);
  }

  void _removeInd(IndUse u) {
    setState(() {
      s.def.inds.remove(u);
      _prune(s.def.up);
      _prune(s.def.down);
    });
  }

  // يحذف الشروط التي أصبحت مراجعها ناقصة بعد حذف مؤشر
  void _prune(Group g) {
    final refs = _refs.toSet();
    g.items.removeWhere((n) => n is Cond && (!refs.contains(n.left) || (n.right != null && !refs.contains(n.right!))));
    for (final n in g.items) {
      if (n is Group) _prune(n);
    }
  }

  Future<void> _addCond(Group g) async {
    final refs = _refs;
    var kind = 'cmp', op = '>';
    var left = refs.contains('price.close') ? 'price.close' : refs.first;
    String? right;
    final level = TextEditingController(text: '0');
    var useLevel = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: _card,
          title: Text(_t('شرط جديد', 'Nouvelle condition', 'New condition')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButton<String>(
                isExpanded: true,
                value: left,
                items: [for (final r in refs) DropdownMenuItem(value: r, child: Text(r))],
                onChanged: (v) => setD(() => left = v!),
              ),
              DropdownButton<String>(
                isExpanded: true,
                value: kind,
                items: [
                  DropdownMenuItem(value: 'cmp', child: Text(_t('مقارنة', 'Comparaison', 'Compare'))),
                  DropdownMenuItem(value: 'crossUp', child: Text(_t('يعبر صعوداً', 'Croise vers le haut', 'Crosses up'))),
                  DropdownMenuItem(value: 'crossDown', child: Text(_t('يعبر هبوطاً', 'Croise vers le bas', 'Crosses down'))),
                ],
                onChanged: (v) => setD(() => kind = v!),
              ),
              if (kind == 'cmp')
                DropdownButton<String>(
                  isExpanded: true,
                  value: op,
                  items: [for (final o in kOps) DropdownMenuItem(value: o, child: Text(o))],
                  onChanged: (v) => setD(() => op = v!),
                ),
              Row(children: [
                Expanded(
                  child: ChoiceChip(
                    label: Text(_t('رقم', 'Nombre', 'Number')),
                    selected: useLevel,
                    onSelected: (_) => setD(() => useLevel = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Text(_t('مؤشر', 'Série', 'Series')),
                    selected: !useLevel,
                    onSelected: (_) => setD(() {
                      useLevel = false;
                      right ??= refs.firstWhere((r) => r != left, orElse: () => refs.first);
                    }),
                  ),
                ),
              ]),
              if (useLevel)
                TextField(controller: level, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true))
              else
                DropdownButton<String>(
                  isExpanded: true,
                  value: right,
                  items: [for (final r in refs) DropdownMenuItem(value: r, child: Text(r))],
                  onChanged: (v) => setD(() => right = v),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_t('إلغاء', 'Annuler', 'Cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_t('إضافة', 'Ajouter', 'Add'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final lv = double.tryParse(level.text.trim().replaceAll(',', '.'));
    try {
      final c = useLevel
          ? Cond(kind: kind, left: left, level: lv ?? 0, op: op)
          : Cond(kind: kind, left: left, right: right, op: op);
      setState(() => g.items.add(c));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Widget _group(Group g, int depth, Group? parent) {
    return Container(
      margin: EdgeInsets.only(top: 6, left: depth * 8.0, right: 0),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line.withOpacity(0.6)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ChoiceChip(label: const Text('AND'), selected: g.op == 'AND', onSelected: (_) => setState(() => g.op = 'AND')),
          const SizedBox(width: 6),
          ChoiceChip(label: const Text('OR'), selected: g.op == 'OR', onSelected: (_) => setState(() => g.op = 'OR')),
          const Spacer(),
          if (parent != null)
            IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => setState(() => parent.items.remove(g))),
        ]),
        for (final n in List<Node>.from(g.items))
          if (n is Cond)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(_condText(n), textDirection: TextDirection.ltr),
              trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => g.items.remove(n))),
            )
          else
            _group(n as Group, depth + 1, g),
        Wrap(spacing: 8, children: [
          TextButton.icon(
              onPressed: _refs.isEmpty ? null : () => _addCond(g),
              icon: const Icon(Icons.add, size: 18),
              label: Text(_t('شرط', 'Condition', 'Condition'))),
          TextButton.icon(
              onPressed: () => setState(() => g.items.add(Group('AND'))),
              icon: const Icon(Icons.account_tree, size: 18),
              label: Text(_t('مجموعة', 'Groupe', 'Group'))),
        ]),
      ]),
    );
  }

  String _condText(Cond c) {
    final r = c.right ?? '${c.level}';
    switch (c.kind) {
      case 'crossUp':
        return '${c.left} ↗ $r';
      case 'crossDown':
        return '${c.left} ↘ $r';
      default:
        return '${c.left} ${c.op} $r';
    }
  }

  Widget _box(String title, List<Widget> children, {Color? color}) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: (color ?? _line).withOpacity(0.7)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...children,
        ]),
      );

  Future<void> _addPair() async {
    if (s.pairs.length >= 5) return;
    final p = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      builder: (_) => const PairSheet(),
    );
    if (p != null && !s.pairs.contains(p)) setState(() => s.pairs.add(p));
  }

  Future<void> _save() async {
    s.name = _name.text.trim();
    s.desc = _desc.text.trim();
    s.def.name = s.name;
    final errs = await CustomStore.upsert(s);
    if (!mounted) return;
    if (errs.isEmpty) {
      Navigator.pop(context, true);
    } else {
      setState(() => errors = errs);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null
            ? _t('استراتيجية جديدة', 'Nouvelle stratégie', 'New strategy')
            : _t('تعديل الاستراتيجية', 'Modifier la stratégie', 'Edit strategy')),
        backgroundColor: const Color(0xFF071230),
      ),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        _box(_t('المعلومات', 'Informations', 'Basics'), [
          TextField(controller: _name, decoration: InputDecoration(labelText: _t('الاسم', 'Nom', 'Name'))),
          TextField(controller: _desc, decoration: InputDecoration(labelText: _t('وصف', 'Description', 'Description'))),
        ]),
        _box(_t('المؤشرات', 'Indicateurs', 'Indicators'), [
          for (final u in List<IndUse>.from(s.def.inds))
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: _line.withOpacity(0.5))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${u.key} (${u.id})', style: const TextStyle(fontWeight: FontWeight.bold))),
                  IconButton(icon: const Icon(Icons.delete_outline, size: 20), onPressed: () => _removeInd(u)),
                ]),
                Wrap(spacing: 8, children: [
                  for (final e in u.params.entries)
                    ActionChip(label: Text('${e.key}: ${e.value}'), onPressed: () => _editParam(u, e.key)),
                ]),
              ]),
            ),
          OutlinedButton.icon(
              onPressed: _addInd,
              icon: const Icon(Icons.add),
              label: Text(_t('إضافة مؤشر', 'Ajouter un indicateur', 'Add indicator'))),
        ]),
        _box(_t('شروط UP', 'Conditions UP', 'UP conditions'), [_group(s.def.up, 0, null)], color: _green),
        _box(_t('شروط DOWN', 'Conditions DOWN', 'DOWN conditions'), [_group(s.def.down, 0, null)], color: _red),
        _box(_t('فريم التحليل', 'Cadre', 'Analysis timeframe'), [
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final t in Cfg.allTfs)
              ChoiceChip(label: Text(t), selected: s.tf == t, onSelected: (_) => setState(() => s.tf = t)),
          ]),
        ]),
        _box(_t('مدة الصفقة', 'Durée du trade', 'Trade duration'), [
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final d in SelectionStore.durations)
              ChoiceChip(label: Text(durText(d)), selected: s.duration == d, onSelected: (_) => setState(() => s.duration = d)),
          ]),
        ]),
        _box(_t('الأزواج (حتى 5)', 'Paires (max 5)', 'Pairs (up to 5)'), [
          if (s.pairs.isEmpty)
            Text(_t('افتراضي: الأزواج المراقبة في التحليل التلقائي', 'Par défaut : paires surveillées', 'Default: pairs watched by auto analysis'),
                style: const TextStyle(fontSize: 12, color: Colors.white54)),
          Wrap(spacing: 8, children: [
            for (final p in s.pairs)
              Chip(label: Text(p), onDeleted: () => setState(() => s.pairs.remove(p))),
          ]),
          OutlinedButton.icon(
              onPressed: _addPair, icon: const Icon(Icons.add), label: Text(_t('إضافة زوج', 'Ajouter une paire', 'Add a pair'))),
        ]),
        if (errors.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: _amber)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(errors.join('\n'), style: const TextStyle(color: _amber, fontSize: 12)),
            ),
          ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: _save,
          style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.black, minimumSize: const Size.fromHeight(50)),
          icon: const Icon(Icons.check),
          label: Text(_t('حفظ الاستراتيجية', 'Enregistrer', 'Save strategy')),
        ),
        const SizedBox(height: 20),
      ]),
    );
  }
}
