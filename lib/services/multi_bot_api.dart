import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UserBotConfig {
  String botName;
  String prefix;
  bool botEnabled;
  bool aiEnabled;
  bool visionEnabled;
  bool pdfReaderEnabled;
  bool antiDeleteEnabled;
  bool antiViewOnceEnabled;
  bool groupsEnabled;
  String personaPreset;
  String customPrompt;
  String geminiApiKey;

  UserBotConfig({
    this.botName = 'ARYOSI',
    this.prefix = '.',
    this.botEnabled = true,
    this.aiEnabled = true,
    this.visionEnabled = true,
    this.pdfReaderEnabled = true,
    this.antiDeleteEnabled = true,
    this.antiViewOnceEnabled = true,
    this.groupsEnabled = false,
    this.personaPreset = 'darija',
    this.customPrompt = '',
    this.geminiApiKey = '',
  });

  factory UserBotConfig.fromJson(Map<String, dynamic> j) => UserBotConfig(
        botName: (j['botName'] ?? 'ARYOSI').toString(),
        prefix: (j['prefix'] ?? '.').toString(),
        botEnabled: j['botEnabled'] != false,
        aiEnabled: j['aiEnabled'] != false,
        visionEnabled: j['visionEnabled'] != false,
        pdfReaderEnabled: j['pdfReaderEnabled'] != false,
        antiDeleteEnabled: j['antiDeleteEnabled'] != false,
        antiViewOnceEnabled: j['antiViewOnceEnabled'] != false,
        groupsEnabled: j['groupsEnabled'] == true,
        personaPreset: (j['personaPreset'] ?? 'darija').toString(),
        customPrompt: (j['customPrompt'] ?? '').toString(),
        geminiApiKey: (j['geminiApiKey'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'botName': botName,
        'prefix': prefix,
        'botEnabled': botEnabled,
        'aiEnabled': aiEnabled,
        'visionEnabled': visionEnabled,
        'pdfReaderEnabled': pdfReaderEnabled,
        'antiDeleteEnabled': antiDeleteEnabled,
        'antiViewOnceEnabled': antiViewOnceEnabled,
        'groupsEnabled': groupsEnabled,
        'personaPreset': personaPreset,
        'customPrompt': customPrompt,
        'geminiApiKey': geminiApiKey,
      };
}

class UserBotStatus {
  final String status;
  final String pairingCode;
  final int messagesReceived;
  final int repliesSent;
  final int dailyUsed;
  final int dailyLimit;
  final bool hasOwnKey;
  final UserBotConfig config;

  UserBotStatus({
    required this.status,
    required this.pairingCode,
    required this.messagesReceived,
    required this.repliesSent,
    required this.dailyUsed,
    required this.dailyLimit,
    required this.hasOwnKey,
    required this.config,
  });

  factory UserBotStatus.fromJson(Map<String, dynamic> j) => UserBotStatus(
        status: (j['status'] ?? 'disconnected').toString(),
        pairingCode: (j['pairingCode'] ?? '').toString(),
        messagesReceived: (j['messagesReceived'] is int) ? j['messagesReceived'] as int : 0,
        repliesSent: (j['repliesSent'] is int) ? j['repliesSent'] as int : 0,
        dailyUsed: (j['dailyUsed'] is int) ? j['dailyUsed'] as int : 0,
        dailyLimit: (j['dailyLimit'] is int) ? j['dailyLimit'] as int : 40,
        hasOwnKey: j['hasOwnKey'] == true,
        config: UserBotConfig.fromJson((j['config'] as Map<String, dynamic>?) ?? {}),
      );
}

class MultiBotApi {
  static const _kServerKey = 'multi_server_url';
  static const _kPhoneKey = 'multi_user_phone';
  static const _kPinKey = 'multi_user_pin';
  static const defaultServerUrl = 'http://78.154.103.44:12676';

  String serverUrl = defaultServerUrl;
  String phone = '';
  String pin = '';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    serverUrl = p.getString(_kServerKey) ?? defaultServerUrl;
    phone = p.getString(_kPhoneKey) ?? '';
    pin = p.getString(_kPinKey) ?? '';
  }

  Future<void> saveUser(String newPhone, String newPin) async {
    phone = newPhone.replaceAll(RegExp(r'[^0-9]'), '');
    pin = newPin.trim();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPhoneKey, phone);
    await p.setString(_kPinKey, pin);
  }

  Future<void> saveServerUrl(String url) async {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    serverUrl = clean.isEmpty ? defaultServerUrl : clean;
    final p = await SharedPreferences.getInstance();
    await p.setString(_kServerKey, serverUrl);
  }

  Future<void> clearUser() async {
    phone = '';
    pin = '';
    final p = await SharedPreferences.getInstance();
    await p.remove(_kPhoneKey);
    await p.remove(_kPinKey);
  }

  bool get hasSavedUser => phone.length >= 10 && pin.length >= 4;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'x-user-pin': pin,
      };

  Future<Map<String, dynamic>> _parse(http.Response res) async {
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(res.body);
      data = decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      throw Exception('رد غير صالح من السيرفر (HTTP ${res.statusCode})');
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && data['ok'] != false) {
      return data;
    }
    throw Exception(data['error']?.toString() ?? 'خطأ في السيرفر (HTTP ${res.statusCode})');
  }

  Future<Map<String, dynamic>> requestPair(String rawPhone, String rawPin) async {
    await saveUser(rawPhone, rawPin);
    final res = await http
        .post(
          Uri.parse('$serverUrl/api/user/pair'),
          headers: _headers,
          body: jsonEncode({'phone': phone, 'pin': pin}),
        )
        .timeout(const Duration(seconds: 35));
    return _parse(res);
  }

  Future<UserBotStatus> getStatus() async {
    final res = await http
        .get(Uri.parse('$serverUrl/api/user/status?phone=$phone'), headers: _headers)
        .timeout(const Duration(seconds: 20));
    return UserBotStatus.fromJson(await _parse(res));
  }

  Future<UserBotConfig> updateConfig(UserBotConfig cfg) async {
    final res = await http
        .post(
          Uri.parse('$serverUrl/api/user/config'),
          headers: _headers,
          body: jsonEncode({'phone': phone, 'config': cfg.toJson()}),
        )
        .timeout(const Duration(seconds: 20));
    final data = await _parse(res);
    return UserBotConfig.fromJson((data['config'] as Map<String, dynamic>?) ?? {});
  }

  Future<void> logout() async {
    final res = await http
        .post(
          Uri.parse('$serverUrl/api/user/logout'),
          headers: _headers,
          body: jsonEncode({'phone': phone}),
        )
        .timeout(const Duration(seconds: 20));
    await _parse(res);
    await clearUser();
  }
}
