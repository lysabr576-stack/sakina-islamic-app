import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/services/ai_assistant_service.dart';

const Color _bg = Color(0xFF0F2A1F);
const Color _card = Color(0xFF1B4332);
const Color _gold = Color(0xFFD9BE6B);

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatTurn> _turns = [];
  bool _busy = false;
  bool _hasKey = true;

  static const _suggestions = [
    'ما فضل صلاة الفجر؟',
    'كيف أصلي صلاة الاستخارة؟',
    'ما حكم الجمع بين الصلاتين في السفر؟',
    'اشرح لي معنى آية الكرسي',
  ];

  @override
  void initState() {
    super.initState();
    _checkKey();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _checkKey() async {
    final k = await AiAssistantService.instance.apiKey();
    if (mounted) setState(() => _hasKey = k != null && k.isNotEmpty);
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty || _busy) return;
    if (!_hasKey) {
      await _openSettings();
      return;
    }
    _ctrl.clear();
    setState(() {
      _turns.add(ChatTurn(true, text));
      _busy = true;
    });
    _toBottom();
    try {
      final answer = await AiAssistantService.instance.ask(_turns);
      if (!mounted) return;
      setState(() => _turns.add(ChatTurn(false, answer)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _turns.add(ChatTurn(false, '⚠️ $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
      _toBottom();
    }
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AiAssistantSettingsScreen()),
    );
    await _checkKey();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          title: Text('المساعد الديني',
              style: GoogleFonts.cairo(
                  color: _gold, fontWeight: FontWeight.bold)),
          iconTheme: const IconThemeData(color: _gold),
          actions: [
            if (_turns.isNotEmpty)
              IconButton(
                tooltip: 'محادثة جديدة',
                icon: const Icon(Icons.add_comment_outlined),
                onPressed: _busy ? null : () => setState(_turns.clear),
              ),
            IconButton(
              tooltip: 'إعدادات المساعد',
              icon: const Icon(Icons.settings_outlined),
              onPressed: _openSettings,
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: _turns.isEmpty ? _intro() : _list(),
            ),
            if (_busy)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _gold),
                    ),
                    const SizedBox(width: 10),
                    Text('جارٍ الكتابة…',
                        style: GoogleFonts.cairo(color: Colors.white70)),
                  ],
                ),
              ),
            _inputBar(),
          ],
        ),
      ),
    );
  }

  Widget _intro() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 20),
        const Icon(Icons.auto_awesome_rounded, color: _gold, size: 54),
        const SizedBox(height: 12),
        Text('اسأل عن دينك',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(
          'يجيبك بالدليل من القرآن والسنة مع ذكر المصدر، وفي الفتاوى الخاصة ينصحك بسؤال أهل العلم.',
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(color: Colors.white70, height: 1.6),
        ),
        if (!_hasKey) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: _gold, foregroundColor: Colors.black),
            onPressed: _openSettings,
            icon: const Icon(Icons.key_rounded),
            label: Text('إضافة مفتاح API',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
        const SizedBox(height: 24),
        for (final s in _suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _send(s),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold.withOpacity(0.35)),
                ),
                child: Row(children: [
                  const Icon(Icons.chat_bubble_outline_rounded,
                      color: _gold, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(s,
                        style: GoogleFonts.cairo(color: Colors.white)),
                  ),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _list() {
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(14),
      itemCount: _turns.length,
      itemBuilder: (_, i) {
        final t = _turns[i];
        return Align(
          alignment:
              t.fromUser ? Alignment.centerRight : Alignment.centerLeft,
          child: GestureDetector(
            onLongPress: () {
              Clipboard.setData(ClipboardData(text: t.text));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم النسخ')),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.86),
              decoration: BoxDecoration(
                color: t.fromUser ? _gold : _card,
                borderRadius: BorderRadius.circular(16),
                border: t.fromUser
                    ? null
                    : Border.all(color: _gold.withOpacity(0.25)),
              ),
              child: SelectableText(
                t.text,
                style: GoogleFonts.cairo(
                  color: t.fromUser ? Colors.black : Colors.white,
                  height: 1.7,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _inputBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: GoogleFonts.cairo(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'اكتب سؤالك…',
                  hintStyle: GoogleFonts.cairo(color: Colors.white38),
                  filled: true,
                  fillColor: _card,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: _gold,
              child: IconButton(
                icon: const Icon(Icons.send_rounded, color: Colors.black),
                onPressed: _busy ? null : () => _send(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AiAssistantSettingsScreen extends StatefulWidget {
  const AiAssistantSettingsScreen({super.key});

  @override
  State<AiAssistantSettingsScreen> createState() =>
      _AiAssistantSettingsScreenState();
}

class _AiAssistantSettingsScreenState extends State<AiAssistantSettingsScreen> {
  final _key = TextEditingController();
  final _base = TextEditingController();
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    () async {
      final s = AiAssistantService.instance;
      _key.text = await s.apiKey() ?? '';
      _base.text = await s.baseUrl();
      if (mounted) setState(() {});
    }();
  }

  @override
  void dispose() {
    _key.dispose();
    _base.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = AiAssistantService.instance;
    await s.setApiKey(_key.text);
    await s.setBaseUrl(_base.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تم الحفظ')));
    Navigator.of(context).pop();
  }

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.cairo(color: Colors.white38),
        filled: true,
        fillColor: _card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          iconTheme: const IconThemeData(color: _gold),
          title: Text('إعدادات المساعد',
              style: GoogleFonts.cairo(
                  color: _gold, fontWeight: FontWeight.bold)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              'المساعد يعمل بنموذج Claude من Anthropic. ضع مفتاح API الخاص بك (يُنشأ من console.anthropic.com). يُحفظ المفتاح على جهازك فقط، ويُرسل أسئلتك مباشرة إلى Anthropic دون المرور بأي خادم آخر. الاستخدام يُحاسب على حسابك.',
              style: GoogleFonts.cairo(color: Colors.white70, height: 1.7),
            ),
            const SizedBox(height: 18),
            Text('مفتاح API',
                style: GoogleFonts.cairo(
                    color: _gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _key,
              obscureText: _hide,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('sk-ant-…').copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility : Icons.visibility_off,
                      color: Colors.white54),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('عنوان الخدمة (متقدم)',
                style: GoogleFonts.cairo(
                    color: _gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _base,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: Colors.white),
              decoration: _dec(AiAssistantService.defaultBaseUrl),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _save,
              child: Text('حفظ',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () async {
                _key.clear();
                await AiAssistantService.instance.setApiKey(null);
                if (mounted) setState(() {});
              },
              child: Text('حذف المفتاح',
                  style: GoogleFonts.cairo(color: Colors.redAccent)),
            ),
            const SizedBox(height: 8),
            Text(
              'تنبيه: المساعد قد يخطئ. تحقق من النصوص الشرعية من مصادرها، واسأل أهل العلم في الفتاوى الخاصة.',
              style: GoogleFonts.cairo(color: Colors.white54, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
