import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatTurn {
  final bool fromUser;
  final String text;
  const ChatTurn(this.fromUser, this.text);
}

/// المساعد الديني: يتصل بـ Claude عبر مفتاح API يدخله المستخدم.
/// المفتاح يُحفظ على الجهاز فقط ولا يوجد داخل التطبيق.
class AiAssistantService {
  AiAssistantService._();
  static final AiAssistantService instance = AiAssistantService._();

  static const _keyApi = 'sakina_ai_api_key';
  static const _keyBase = 'sakina_ai_base_url';
  static const defaultBaseUrl = 'https://api.anthropic.com';
  static const model = 'claude-sonnet-5-5';

  static const systemPrompt = '''أنت «مساعد سكينة» الديني داخل تطبيق إسلامي. تجيب بالعربية الفصحى المبسّطة وبأدب ولطف.
القواعد:
- استدل بالقرآن الكريم والسنة الصحيحة، واذكر المصدر: اسم السورة ورقم الآية، أو الكتاب (البخاري، مسلم…) كلما كان ذلك يقينياً عندك.
- إن لم تكن متأكداً من نص أو درجة حديث أو رقمه فقل ذلك صراحة، ولا تختلق آية أو حديثاً أو قولاً لعالم أبداً.
- في المسائل الخلافية اعرض أقوال المذاهب المعتبرة بإيجاز دون ترجيح متعسف.
- في الفتاوى الخاصة (طلاق، ميراث، معاملات مالية معقدة، حالات شخصية) وضّح الحكم العام ثم انصح بسؤال عالم أو دار الإفتاء (مثل دار الإفتاء المصرية) ولا تصدر فتوى نهائية.
- لا تتكلم في السياسة الحزبية ولا تكفّر أحداً ولا تسخر من أي دين أو مذهب.
- إن كان السؤال خارج نطاق الدين فاعتذر بلطف ووجّه المستخدم للموضوع الديني.
- اجعل الجواب مختصراً ومنظماً، وانتهِ بسطر قصير للمصدر أو للتنبيه عند الحاجة.''';

  Future<String?> apiKey() async =>
      (await SharedPreferences.getInstance()).getString(_keyApi);

  Future<void> setApiKey(String? v) async {
    final p = await SharedPreferences.getInstance();
    if (v == null || v.trim().isEmpty) {
      await p.remove(_keyApi);
    } else {
      await p.setString(_keyApi, v.trim());
    }
  }

  Future<String> baseUrl() async =>
      (await SharedPreferences.getInstance()).getString(_keyBase) ??
      defaultBaseUrl;

  Future<void> setBaseUrl(String? v) async {
    final p = await SharedPreferences.getInstance();
    final t = (v ?? '').trim();
    if (t.isEmpty || t == defaultBaseUrl) {
      await p.remove(_keyBase);
    } else {
      await p.setString(_keyBase, t.endsWith('/') ? t.substring(0, t.length - 1) : t);
    }
  }

  /// يرسل المحادثة ويعيد رد المساعد. يرمي رسالة عربية مفهومة عند الخطأ.
  Future<String> ask(List<ChatTurn> history) async {
    final key = await apiKey();
    if (key == null || key.isEmpty) {
      throw 'أضف مفتاح API من إعدادات المساعد أولاً.';
    }
    final base = await baseUrl();

    // آخر 20 رسالة، ويجب أن تبدأ برسالة المستخدم وتتناوب الأدوار.
    var turns = history.length > 20
        ? history.sublist(history.length - 20)
        : List<ChatTurn>.from(history);
    while (turns.isNotEmpty && !turns.first.fromUser) {
      turns = turns.sublist(1);
    }
    final messages = <Map<String, String>>[];
    for (final t in turns) {
      final role = t.fromUser ? 'user' : 'assistant';
      if (messages.isNotEmpty && messages.last['role'] == role) {
        messages.last['content'] = '${messages.last['content']}\n${t.text}';
      } else {
        messages.add({'role': role, 'content': t.text});
      }
    }
    if (messages.isEmpty) throw 'اكتب سؤالك أولاً.';

    try {
      final res = await Dio().post<Map<String, dynamic>>(
        '$base/v1/messages',
        data: {
          'model': model,
          'max_tokens': 1200,
          'system': systemPrompt,
          'messages': messages,
        },
        options: Options(
          headers: {
            'x-api-key': key,
            'anthropic-version': '2023-06-01',
            'content-type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final content = res.data?['content'];
      if (content is List) {
        final text = content
            .whereType<Map>()
            .where((b) => b['type'] == 'text')
            .map((b) => '${b['text']}')
            .join('\n')
            .trim();
        if (text.isNotEmpty) return text;
      }
      throw 'رد غير متوقع من الخدمة.';
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 || code == 403) {
        throw 'المفتاح غير صالح أو لا يملك صلاحية. تحقق منه في الإعدادات.';
      }
      if (code == 429) throw 'تجاوزت حد الاستخدام مؤقتاً. حاول بعد قليل.';
      if (code == 402 || code == 400) {
        final msg = '${e.response?.data}';
        if (msg.contains('credit')) {
          throw 'رصيد حسابك في Anthropic غير كافٍ.';
        }
        throw 'تعذّر تنفيذ الطلب (400).';
      }
      if (code != null && code >= 500) {
        throw 'الخدمة مشغولة حالياً. حاول لاحقاً.';
      }
      throw 'تعذّر الاتصال. تأكد من الإنترنت وحاول مجدداً.';
    }
  }
}
