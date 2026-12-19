import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import 'services/multi_bot_api.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AryosiConnectApp());
}

class AryosiConnectApp extends StatelessWidget {
  const AryosiConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ARYOSI Connect',
      debugShowCheckedModeBanner: false,
      theme: buildLuxuryTheme(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const ConnectHomeScreen(),
    );
  }
}

class ConnectHomeScreen extends StatefulWidget {
  const ConnectHomeScreen({super.key});

  @override
  State<ConnectHomeScreen> createState() => _ConnectHomeScreenState();
}

class _ConnectHomeScreenState extends State<ConnectHomeScreen> {
  final MultiBotApi _api = MultiBotApi();
  final _phoneCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _botNameCtrl = TextEditingController(text: 'ARYOSI');
  final _promptCtrl = TextEditingController();
  final _geminiCtrl = TextEditingController();

  bool _busy = false;
  String _pairingCode = '';
  UserBotStatus? _status;
  UserBotConfig _cfg = UserBotConfig();
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _phoneCtrl.dispose();
    _pinCtrl.dispose();
    _botNameCtrl.dispose();
    _promptCtrl.dispose();
    _geminiCtrl.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    await _api.load();
    _phoneCtrl.text = _api.phone;
    _pinCtrl.text = _api.pin;
    if (_api.hasSavedUser) {
      await _refreshStatus(silent: true);
    }
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (_api.hasSavedUser && mounted) {
        _refreshStatus(silent: true);
      }
    });
  }

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? GoldColors.danger.withValues(alpha: 0.9) : GoldColors.bgSurface,
      ),
    );
  }

  Future<void> _refreshStatus({bool silent = false}) async {
    if (!_api.hasSavedUser) return;
    if (!silent) setState(() => _busy = true);
    try {
      final st = await _api.getStatus();
      if (!mounted) return;
      setState(() {
        _status = st;
        _cfg = st.config;
        if (st.status == 'open') _pairingCode = '';
        _botNameCtrl.text = st.config.botName;
        _promptCtrl.text = st.config.customPrompt;
        _geminiCtrl.text = st.config.geminiApiKey;
      });
    } catch (e) {
      if (!silent) _toast(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted && !silent) setState(() => _busy = false);
    }
  }

  Future<void> _generateCode() async {
    final phone = _phoneCtrl.text.trim();
    final pin = _pinCtrl.text.trim();
    if (phone.length < 10 || pin.length < 4) {
      _toast('أدخل الرقم مع رمز الدولة (مثال: 2126...) ورمز سري من 4 أرقام', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final data = await _api.requestPair(phone, pin);
      if (data['alreadyConnected'] == true) {
        _toast('رقمك متصل بالبوت مسبقاً ✅');
        await _refreshStatus(silent: true);
      } else {
        setState(() => _pairingCode = (data['code'] ?? '').toString());
        _toast('تم توليد كود الربط! أدخله في واتساب ← الأجهزة المرتبطة');
      }
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveConfig({String? msg}) async {
    try {
      final updated = await _api.updateConfig(_cfg);
      setState(() => _cfg = updated);
      if (msg != null) _toast(msg);
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  Future<void> _showServerSettingsDialog() async {
    final ctrl = TextEditingController(text: _api.serverUrl);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعداد رابط السيرفر'),
        content: TextField(
          controller: ctrl,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: 'رابط السيرفر', hintText: 'http://78.154.103.44:12676'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true) {
      await _api.saveServerUrl(ctrl.text);
      _toast('تم حفظ رابط السيرفر ✅');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isConnected = _status?.status == 'open';

    return Scaffold(
      appBar: AppBar(
        title: const Text('ARYOSI Connect'),
        actions: [
          if (_api.hasSavedUser)
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: GoldColors.goldBright),
              onPressed: () => _refreshStatus(),
            ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: GoldColors.textMuted),
            onPressed: _showServerSettingsDialog,
          ),
        ],
      ),
      body: isConnected ? _buildDashboard() : _buildConnectScreen(),
    );
  }

  Widget _buildConnectScreen() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: GoldColors.gold.withValues(alpha: 0.14),
              border: Border.all(color: GoldColors.gold, width: 2),
            ),
            child: const Icon(Icons.smart_toy_rounded, color: GoldColors.goldBright, size: 40),
          ),
        ),
        const SizedBox(height: 14),
        const Center(
          child: Text(
            'شغّل بوت واتساب ديالك في 30 ثانية',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: GoldColors.goldBright),
          ),
        ),
        const SizedBox(height: 6),
        const Center(
          child: Text(
            'أدخل رقمك ورمز سري خاص بك، وخذ كود الربط مباشرة',
            style: TextStyle(color: GoldColors.textMuted, fontSize: 13),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم الواتساب (مع رمز الدولة بدون +)',
                    hintText: '212612345678',
                    prefixIcon: Icon(Icons.phone_android_rounded, color: GoldColors.gold),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رمز سري خاص بك (4 أرقام لحماية بوتك)',
                    hintText: '1234',
                    prefixIcon: Icon(Icons.lock_outline_rounded, color: GoldColors.gold),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _generateCode,
                    icon: _busy
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.qr_code_2_rounded),
                    label: Text(_busy ? 'جاري التوليد...' : 'توليد كود الربط الآن'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_pairingCode.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Text('كود الربط الخاص بك (اضغط للنسخ)', style: TextStyle(color: GoldColors.goldBright, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: _pairingCode));
                      _toast('تم نسخ الكود $_pairingCode ✅');
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: GoldColors.gold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: GoldColors.gold, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          _pairingCode,
                          style: const TextStyle(fontSize: 30, letterSpacing: 5, fontWeight: FontWeight.w900, color: GoldColors.goldBright),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '1. افتح واتساب ← الأجهزة المرتبطة ← ربط جهاز\n2. اختر "الربط برقم الهاتف" وأدخل الكود أعلاه\n3. ستفتح لوحة التحكم تلقائياً فور الاتصال ✅',
                    style: TextStyle(color: GoldColors.textMuted, fontSize: 13, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDashboard() {
    final st = _status!;
    final presets = <String, String>{
      'darija': '😂 مغربي ضحاك',
      'formal': '💼 رسمي',
      'store': '🛍️ متجر',
      'custom': '✨ مخصص',
    };

    return RefreshIndicator(
      color: GoldColors.gold,
      onRefresh: () => _refreshStatus(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF4ADE80), size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('البوت متصل وخدام 24/7', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: GoldColors.goldBright)),
                            Text('+${_api.phone}', style: const TextStyle(color: GoldColors.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _statBox('الوارد', '${st.messagesReceived}'),
                      const SizedBox(width: 8),
                      _statBox('الردود', '${st.repliesSent}'),
                      const SizedBox(width: 8),
                      _statBox('اليومي', st.hasOwnKey ? 'مفتوح' : '${st.dailyUsed}/${st.dailyLimit}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('شخصية البوت', style: TextStyle(fontWeight: FontWeight.bold, color: GoldColors.goldBright)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: presets.entries.map((e) {
                      final sel = _cfg.personaPreset == e.key;
                      return ChoiceChip(
                        label: Text(e.value),
                        selected: sel,
                        selectedColor: GoldColors.gold,
                        labelStyle: TextStyle(color: sel ? GoldColors.onGold : GoldColors.textPrimary, fontWeight: FontWeight.bold),
                        onSelected: (_) {
                          setState(() => _cfg.personaPreset = e.key);
                          _saveConfig(msg: 'تم تبديل الشخصية ✅');
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('تشغيل البوت'),
                  value: _cfg.botEnabled,
                  activeTrackColor: GoldColors.gold,
                  onChanged: (v) { setState(() => _cfg.botEnabled = v); _saveConfig(); },
                ),
                SwitchListTile(
                  title: const Text('الذكاء الاصطناعي (Gemini)'),
                  value: _cfg.aiEnabled,
                  activeTrackColor: GoldColors.gold,
                  onChanged: (v) { setState(() => _cfg.aiEnabled = v); _saveConfig(); },
                ),
                SwitchListTile(
                  title: const Text('تحليل الصور وقراءة PDF'),
                  value: _cfg.visionEnabled && _cfg.pdfReaderEnabled,
                  activeTrackColor: GoldColors.gold,
                  onChanged: (v) {
                    setState(() {
                      _cfg.visionEnabled = v;
                      _cfg.pdfReaderEnabled = v;
                    });
                    _saveConfig();
                  },
                ),
                SwitchListTile(
                  title: const Text('كشف المحذوفات وعرض مرة واحدة'),
                  value: _cfg.antiDeleteEnabled && _cfg.antiViewOnceEnabled,
                  activeTrackColor: GoldColors.gold,
                  onChanged: (v) {
                    setState(() {
                      _cfg.antiDeleteEnabled = v;
                      _cfg.antiViewOnceEnabled = v;
                    });
                    _saveConfig();
                  },
                ),
                SwitchListTile(
                  title: const Text('تفعيل البوت في المجموعات'),
                  value: _cfg.groupsEnabled,
                  activeTrackColor: GoldColors.gold,
                  onChanged: (v) { setState(() => _cfg.groupsEnabled = v); _saveConfig(); },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('تخصيص البوت', style: TextStyle(fontWeight: FontWeight.bold, color: GoldColors.goldBright)),
                  const SizedBox(height: 10),
                  TextField(controller: _botNameCtrl, decoration: const InputDecoration(labelText: 'اسم البوت')),
                  const SizedBox(height: 10),
                  TextField(controller: _promptCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'شخصية مخصصة (اختياري)')),
                  const SizedBox(height: 10),
                  TextField(controller: _geminiCtrl, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'مفتاح Gemini الخاص بك (اختياري لفتح الحد اليومي)')),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _cfg.botName = _botNameCtrl.text.trim().isEmpty ? 'ARYOSI' : _botNameCtrl.text.trim();
                        _cfg.customPrompt = _promptCtrl.text.trim();
                        _cfg.geminiApiKey = _geminiCtrl.text.trim();
                        if (_cfg.customPrompt.isNotEmpty) _cfg.personaPreset = 'custom';
                        _saveConfig(msg: 'تم حفظ إعداداتك ✅');
                      },
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('حفظ التخصيص'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: GoldColors.danger,
              side: BorderSide(color: GoldColors.danger.withValues(alpha: 0.6)),
            ),
            onPressed: () async {
              try {
                await _api.logout();
                setState(() {
                  _status = null;
                  _pairingCode = '';
                });
                _toast('تم فصل البوت وحذف جلستك ✅');
              } catch (e) {
                _toast(e.toString().replaceFirst('Exception: ', ''), isError: true);
              }
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('فصل رقمي وإيقاف البوت'),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: GoldColors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: GoldColors.gold.withValues(alpha: 0.16)),
        ),
        child: Column(
          children: [
            Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: GoldColors.goldBright)),
            Text(label, style: const TextStyle(fontSize: 12, color: GoldColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
