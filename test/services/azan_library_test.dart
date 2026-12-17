import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/services/azan_library.dart';

void main() {
  group('parseIslamwebAdhanPage', () {
    test('extracts audio id, title, and direct audio URL', () {
      const html = '''
        <li>
          <a href="/adhan?audioid=123">Listen</a>
          <span>event_label: "123:أذان الحرم المكي"</span>
          <audio src="https://cdn.example.com/audio/adhan-123.mp3"></audio>
        </li>
      ''';

      final result = parseIslamwebAdhanPage(html);

      expect(result, hasLength(1));
      expect(result.single['id'], 123);
      expect(result.single['title'], 'أذان الحرم المكي');
      expect(result.single['url'], 'https://cdn.example.com/audio/adhan-123.mp3');
    });

    test('ignores list items without a direct audio URL or audio id', () {
      const html = '''
        <li><a href="/adhan?audioid=123">No audio URL</a></li>
        <li><a href="/adhan">Audio without id</a>
          <audio src="https://cdn.example.com/audio/adhan.mp3"></audio>
        </li>
      ''';

      expect(parseIslamwebAdhanPage(html), isEmpty);
    });

    test('uses a fallback title when no title metadata exists', () {
      const html = '''
        <li>
          <a href="/adhan?audioid=456">Listen</a>
          <audio src="https://cdn.example.com/audio/adhan-456.mp3"></audio>
        </li>
      ''';

      final result = parseIslamwebAdhanPage(html);

      expect(result.single['title'], 'Adhan 456');
    });
  });
}
