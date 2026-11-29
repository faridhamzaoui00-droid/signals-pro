import 'package:flutter/material.dart';
import 'builder_page.dart';
import 'ind/custom_runner.dart';
import 'ind/custom_store.dart';
import 'l10n.dart';

String _t(String ar, String fr, String en) {
  final l = langNotifier.value;
  return l == 'ar' ? ar : (l == 'fr' ? fr : en);
}

const _card = Color(0xFF0A1A3F);
const _line = Color(0xFF1F4FB5);
const _blue = Color(0xFF2E7BFF);
const _green = Color(0xFF2BE86F);

class CustomPage extends StatefulWidget {
  const CustomPage({super.key});
  @override
  State<CustomPage> createState() => _CustomPageState();
}

class _CustomPageState extends State<CustomPage> {
  final R = CustomRunner.I;

  void _r() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    langNotifier.addListener(_r);
    R.changed.addListener(_r);
    R.load().then((_) => _r());
  }

  @override
  void dispose() {
    langNotifier.removeListener(_r);
    R.changed.removeListener(_r);
    super.dispose();
  }

  Future<void> _open([CustomStrategy? s]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BuilderPage(initial: s)),
    );
    if (saved == true) {
      if (s != null) R.reset(s.id);
      await R.reload();
    }
  }

  Future<void> _toggle(CustomStrategy s, bool v) async {
    await CustomStore.setEnabled(s.id, v);
    R.reset(s.id);
    await R.reload();
  }

  Future<void> _delete(CustomStrategy s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _card,
        title: Text(_t('حذف الاستراتيجية', 'Supprimer', 'Delete strategy')),
        content: Text(s.name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('إلغاء', 'Annuler', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(_t('حذف', 'Supprimer', 'Delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await CustomStore.delete(s.id);
    R.reset(s.id);
    await R.reload();
  }

  Widget _card2(CustomStrategy s) {
    final st = R.statusFor(s.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: (s.enabled ? _green : _line).withOpacity(0.7)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(s.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          Switch(value: s.enabled, onChanged: (v) => _toggle(s, v)),
        ]),
        if (s.desc.isNotEmpty) Text(s.desc, style: const TextStyle(fontSize: 13, color: Colors.white70)),
        const SizedBox(height: 4),
        Text(
            '${s.def.inds.map((u) => '${u.key}').join(' + ')}  •  ${s.tf}  •  ${durText(s.duration)}',
            style: const TextStyle(fontSize: 12, color: Colors.white54)),
        if (s.enabled && st.isNotEmpty)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(st, style: const TextStyle(fontSize: 11, color: Colors.white38)),
          ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: OutlinedButton.icon(
                  onPressed: () => _open(s),
                  icon: const Icon(Icons.edit, size: 18),
                  label: Text(_t('تعديل', 'Modifier', 'Edit')))),
          const SizedBox(width: 6),
          IconButton(
              tooltip: _t('نسخ', 'Dupliquer', 'Duplicate'),
              icon: const Icon(Icons.copy),
              onPressed: () async {
                await CustomStore.duplicate(s.id);
                await R.reload();
              }),
          IconButton(
              tooltip: _t('حذف', 'Supprimer', 'Delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(s)),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = R.list.where((s) => s.enabled).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('استراتيجياتي المخصصة', 'Mes stratégies', 'My custom strategies')),
        backgroundColor: const Color(0xFF071230),
      ),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Text('${R.list.length} ${_t('استراتيجية', 'stratégies', 'strategies')} • $active ${_t('نشطة', 'actives', 'active')}',
            style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () => _open(),
          style: ElevatedButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.add),
          label: Text(_t('إضافة استراتيجية', 'Ajouter une stratégie', 'Add new strategy')),
        ),
        const SizedBox(height: 12),
        if (R.list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(30),
            child: Center(
                child: Text(_t('لا توجد استراتيجيات مخصصة بعد', 'Aucune stratégie personnalisée', 'No custom strategies yet'),
                    style: const TextStyle(color: Colors.white54))),
          ),
        for (final s in R.list) _card2(s),
        Text(
            _t('تنبيه: لا تضمن أرباحاً. اختبرها تاريخياً قبل الاعتماد عليها (الاختبار التاريخي للمخصصة غير مضاف بعد). وتعمل والتطبيق مفتوح.',
                "Attention : aucun gain garanti. Test historique non disponible pour les stratégies personnalisées pour l'instant. Fonctionne application ouverte.",
                'Warning: no profit is guaranteed. A backtest for custom strategies is not available yet. Runs while the app is open.'),
            style: const TextStyle(fontSize: 12, color: Colors.amber)),
      ]),
    );
  }
}
