import 'package:flutter_test/flutter_test.dart';

import 'package:enervara/core/api/sse_client.dart';

/// Simulates the read loop: feed arbitrary chunk boundaries, collect dispatched
/// JSON payloads, then flush the tail exactly as `streamChatMessage` does.
({bool done, List<Map<String, dynamic>> jsons}) runStream(List<String> chunks) {
  var buf = '';
  final jsons = <Map<String, dynamic>>[];
  var done = false;

  void drain() {
    final split = extractSseEvents(buf);
    buf = split.rest;
    for (final ev in split.events) {
      final payload = sseEventData(ev);
      if (payload == null) continue;
      final parsed = parseSsePayload(payload);
      if (parsed.done) {
        done = true;
        continue;
      }
      if (parsed.json != null) jsons.add(parsed.json!);
    }
  }

  for (final c in chunks) {
    buf += c;
    drain();
  }
  if (buf.trim().isNotEmpty) {
    final payload = sseEventData(buf);
    if (payload != null) {
      final parsed = parseSsePayload(payload);
      if (parsed.done) {
        done = true;
      } else if (parsed.json != null) {
        jsons.add(parsed.json!);
      }
    }
  }
  return (done: done, jsons: jsons);
}

void main() {
  group('extractSseEvents — streaming boundaries', () {
    test('splits multiple complete events from one chunk', () {
      final r = extractSseEvents('data: a\n\ndata: b\n\n');
      expect(r.events, ['data: a', 'data: b']);
      expect(r.rest, '');
    });

    test('keeps a partial event as rest (one network chunk != one event)', () {
      final r = extractSseEvents('data: {"type":"chun');
      expect(r.events, isEmpty);
      expect(r.rest, 'data: {"type":"chun');
    });

    test('does not lose content when an event is split across chunks', () {
      final r = runStream(['data: {"type":"chunk","da', 'ta":"hi"}\n\n']);
      expect(r.jsons, [
        {'type': 'chunk', 'data': 'hi'},
      ]);
    });

    test('handles many events arriving in a single chunk', () {
      final r = runStream([
        'data: {"type":"chunk","data":"a"}\n\ndata: {"type":"chunk","data":"b"}\n\ndata: {"type":"done"}\n\n',
      ]);
      expect(r.jsons, [
        {'type': 'chunk', 'data': 'a'},
        {'type': 'chunk', 'data': 'b'},
        {'type': 'done'},
      ]);
    });

    test('flushes a final event that arrived without a trailing blank line', () {
      final r = runStream(['data: {"type":"done","show_doctor_summary":true}']);
      expect(r.jsons, [
        {'type': 'done', 'show_doctor_summary': true},
      ]);
    });

    test('recognises the [DONE] terminator', () {
      final r = runStream(['data: {"type":"chunk","data":"x"}\n\ndata: [DONE]\n\n']);
      expect(r.done, isTrue);
      expect(r.jsons.length, 1);
    });
  });

  group('sseEventData', () {
    test('strips the single optional space after data:', () {
      expect(sseEventData('data: hello'), 'hello');
      expect(sseEventData('data:hello'), 'hello');
    });
    test('concatenates multiple data lines per the SSE spec', () {
      expect(sseEventData('data: line1\ndata: line2'), 'line1\nline2');
    });
    test('tolerates CRLF line endings', () {
      expect(sseEventData('data: x\r\ndata: y'), 'x\ny');
    });
    test('returns null for comment/heartbeat events with no data line', () {
      expect(sseEventData(': keep-alive'), isNull);
    });
  });

  group('parseSsePayload', () {
    test('[DONE] is the terminator', () {
      expect(parseSsePayload('[DONE]').done, isTrue);
    });
    test('parses a JSON object', () {
      expect(parseSsePayload('{"a":1}').json, {'a': 1});
    });
    test('malformed or non-object JSON yields null without throwing', () {
      expect(parseSsePayload('{oops').json, isNull);
      expect(parseSsePayload('[1,2]').json, isNull);
      expect(parseSsePayload('{oops').done, isFalse);
    });
  });
}
