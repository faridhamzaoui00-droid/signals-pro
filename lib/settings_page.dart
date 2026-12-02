import 'dart:async';
import 'package:flutter/material.dart';
import 'engine/po_client.dart';
import 'engine/po_probe.dart';
import 'frames_probe.dart';
import 'l10n.dart';

const _card = Color(0xFF0A1A3F);
const _line = Color(0xFF1F4FB5);
const _blue = Color(0xFF2E7BFF);
const _green = Color(0xFF2BE86F);
const _amber = Color(0xFFFFB020);

String _t(String ar, String fr, String en) {
  final l = langNotifier.value;
  return l == 'ar' ? ar : (l == 'fr' ? fr : en);
}

String _err(String k) {
  switch (k) {
    case 'na_no_key':
      return _t('احفظ الـ SSID أولاً', "Enregistrez d'abord le SSID", 'Save the SSID first');
    case 'na_net':
      return _t('لا يوجد اتصال بالإنترنت أو الخادم', 'Pas de connexion Internet ou au serveur',
          'No internet or server connection');
  }
  return _t('تعذر الاتصال (قد يكون المفتاح منتهياً، انسخ SSID جديداً)',
      'Connexion impossible (clé peut-être expirée, copiez un nouveau SSID)',
      'Could not connect (the key may have expired, copy a fresh SSID)');
}

Widget _section(String title, IconData icon, List<Widget> children) {
  return Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _line.withOpacity(0.7)),
      boxShadow: [BoxShadow(color: _line.withOpacity(0.25), blurRadius: 10)],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, color: _blue, size: 26),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        ),
      ]),
      const SizedBox(height: 10),
      ...children,
    ]),
  );
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  void _onLang() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    langNotifier.addListener(_onLang);
  }

  @override
  void dispose() {
    langNotifier.removeListener(_onLang);
    super.dispose();
  }

  Widget _langTile(String code, String label) {
    final sel = langNotifier.value == code;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontSize: 17)),
      trailing: sel
          ? const Icon(Icons.check_circle, color: _green)
          : const Icon(Icons.circle_outlined, color: Colors.white38),
      onTap: () => saveLang(code),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      children: [
        Text(tr('settings_title'),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        _section(tr('lang_title'), Icons.language, [
          _langTile('ar', 'العربية'),
          _langTile('fr', 'Français'),
          _langTile('en', 'English'),
        ]),
        const PoProbeCard(),
        const _ConnCard(),
        const FramesProbeCard(),
        _section(_t('الاستراتيجيات والتحليل', 'Stratégies et analyse', 'Strategies and analysis'), Icons.psychology, [
          Text(
              _t('كل ما يخص الاستراتيجيات والمؤشرات والفريمات والاختبار التاريخي في تبويب «الاستراتيجيات».',
                  "Tout ce qui concerne stratégies, indicateurs, cadres et test historique est dans l'onglet « Stratégies ».",
                  'Everything about strategies, indicators, timeframes and backtests is in the “Strategies” tab.'),
              style: const TextStyle(fontSize: 13, color: Colors.white70)),
        ]),
        _section(tr('ver_title'), Icons.info_outline, [
          const Text('Farid Hamzaoui Signals Pro', style: TextStyle(fontSize: 16)),
          const SizedBox(height: 4),
          Text(tr('ver_number'), style: const TextStyle(color: Colors.white70)),
        ]),
      ],
    );
  }
}

class _ConnCard extends StatefulWidget {
  const _ConnCard();
  @override
  State<_ConnCard> createState() => _ConnCardState();
}

class _ConnCardState extends State<_ConnCard> {
  Timer? _timer;
  bool busy = false;
  String msg = '';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _reconnect() async {
    setState(() {
      busy = true;
      msg = '';
    });
    final e = await PoClient.I.reconnect();
    if (!mounted) return;
    setState(() {
      busy = false;
      msg = e == null ? _t('تم الاتصال', 'Connecté', 'Connected') : _err(e);
    });
  }

  Future<void> _refresh() async {
    PoClient.I.clearCache();
    final e = await PoClient.I.connect();
    if (!mounted) return;
    setState(() => msg = e == null
        ? _t('تم مسح البيانات المخزنة، وستُجلب من جديد عند التحليل', 'Cache vidé, les données seront rechargées',
            'Cache cleared, data will be reloaded on the next analysis')
        : _err(e));
  }

  Widget _row(String k, String v, {Color? c}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(color: Colors.white70, fontSize: 13))),
          Text(v, style: TextStyle(fontWeight: FontWeight.bold, color: c ?? Colors.white)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final p = PoClient.I;
    final on = p.connected.value;
    final age = p.lastTickMs == 0
        ? '—'
        : '${((DateTime.now().millisecondsSinceEpoch - p.lastTickMs) / 1000).round()} s';
    final otc = p.assets.where((a) => a.open && a.symbol.endsWith('_otc')).length;
    return _section(
        _t('حالة الاتصال والأسعار الحية', 'État de la connexion et prix en direct',
            'Connection and live prices'),
        Icons.speed,
        [
          _row(_t('الاتصال', 'Connexion', 'Connection'),
              on ? _t('متصل', 'Connecté', 'Connected') : _t('غير متصل', 'Déconnecté', 'Disconnected'),
              c: on ? _green : _amber),
          _row(_t('الزوج المراقَب', 'Paire suivie', 'Watched pair'), p.symbol ?? '—'),
          _row(_t('آخر سعر', 'Dernier prix', 'Last price'), p.lastPrice?.toString() ?? '—'),
          _row(_t('عمر آخر سعر', 'Âge du dernier prix', 'Last price age'), age),
          _row(_t('أزواج OTC المفتوحة', 'Paires OTC ouvertes', 'Open OTC pairs'), '$otc'),
          _row(_t('خطأ ساعة هاتفك', "Écart de l'horloge", 'Phone clock error'),
              '${(p.skewMs / 1000).toStringAsFixed(1)} s'),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: ElevatedButton(
                onPressed: busy ? null : _reconnect,
                style: ElevatedButton.styleFrom(
                    backgroundColor: _blue, foregroundColor: Colors.white),
                child: Text(_t('إعادة الاتصال', 'Reconnecter', 'Reconnect')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: busy ? null : _refresh,
                child: Text(_t('تحديث البيانات', 'Actualiser les données', 'Refresh data')),
              ),
            ),
          ]),
          if (msg.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(msg, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ]);
  }
}
