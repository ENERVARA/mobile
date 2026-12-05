import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_client.dart';
import 'token_store.dart';

/// Typed callbacks for the chat SSE stream (mirrors `useChatStream.ts`).
class ChatStreamHandlers {
  final void Function(String text)? onChunk;
  final void Function(Map<String, dynamic> payload)? onDone;
  final void Function(String message)? onError;
  final void Function(Map<String, dynamic> block)? onBlock;

  /// Care-journey update (raw — normalised by `parseCareJourney`). Arrives as a
  /// `journey` event mid-turn and/or on the `done` payload.
  final void Function(dynamic journey)? onJourney;

  const ChatStreamHandlers({
    this.onChunk,
    this.onDone,
    this.onError,
    this.onBlock,
    this.onJourney,
  });
}

// ─── Pure SSE framing helpers (mirror `features/chat/hooks/sse.ts`) ───────────

/// Complete events split out of an accumulated buffer, plus the trailing partial.
typedef SseSplit = ({List<String> events, String rest});

/// Splits accumulated buffer text into complete SSE events (separated by a
/// blank line) + the trailing partial. Robust to several events per chunk and
/// to events split across chunks. The last segment is always treated as
/// incomplete and returned as `rest` — flush it explicitly at stream end.
SseSplit extractSseEvents(String buffer) {
  final segments = buffer.split('\n\n');
  final rest = segments.removeLast();
  return (events: segments.where((e) => e.trim().isNotEmpty).toList(), rest: rest);
}

/// Joins all `data:` lines of one event into a single payload. Per the SSE spec
/// a single optional space after the colon is stripped and several `data:` lines
/// join with `\n`. Null when the event carries no data line (a comment /
/// heartbeat such as `: keep-alive`).
String? sseEventData(String event) {
  final lines = event
      .split(RegExp(r'\r?\n'))
      .where((l) => l.startsWith('data:'))
      .map((l) => l.replaceFirst(RegExp(r'^data:\s?'), ''))
      .toList();
  return lines.isEmpty ? null : lines.join('\n');
}

/// Interprets one event's data payload: `[DONE]` is the terminator; malformed
/// JSON yields `json == null` so the caller can skip it. Never throws.
({bool done, Map<String, dynamic>? json}) parseSsePayload(String payload) {
  if (payload == '[DONE]') return (done: true, json: null);
  try {
    final parsed = jsonDecode(payload);
    return (done: false, json: parsed is Map<String, dynamic> ? parsed : null);
  } catch (_) {
    return (done: false, json: null);
  }
}

void _dispatch(Map<String, dynamic> evt, ChatStreamHandlers h) {
  switch (evt['type']) {
    case 'chunk':
      if (evt['data'] is String) h.onChunk?.call(evt['data'] as String);
      break;
    case 'done':
      h.onDone?.call(evt);
      if (evt['journey'] != null) h.onJourney?.call(evt['journey']);
      break;
    case 'journey':
      h.onJourney?.call(evt['journey'] ?? evt['data']);
      break;
    case 'error':
      h.onError?.call(evt['message'] is String ? evt['message'] as String : 'Chat error');
      break;
    case 'block':
      final block = evt['block'];
      if (block is Map<String, dynamic>) h.onBlock?.call(block);
      break;
    default:
      // Unknown / metadata / status event — intentionally ignored (not content).
      break;
  }
}

/// The backend's JSON error envelope (`{ message }`) from a failed stream
/// request, falling back to `HTTP <status>` — what the web surfaces as the
/// panel's error line.
Future<String> _errorMessageOf(Response<dynamic>? res, int status) async {
  var message = 'HTTP $status';
  try {
    final data = res?.data;
    final dynamic body;
    if (data is ResponseBody) {
      final bytes = <int>[];
      await for (final chunk in data.stream) {
        bytes.addAll(chunk);
      }
      body = jsonDecode(utf8.decode(bytes));
    } else {
      body = data;
    }
    if (body is Map && body['message'] is String && (body['message'] as String).isNotEmpty) {
      message = body['message'] as String;
    }
  } catch (_) {
    /* not JSON — keep the generic message */
  }
  return message;
}

/// POSTs a user message to the backend's SSE proxy and parses the streamed
/// `data: {...}` events into typed callbacks. 1:1 port of the web parser.
Future<void> streamChatMessage({
  required String conversationId,
  required String content,
  CancelToken? cancelToken,
  ChatStreamHandlers handlers = const ChatStreamHandlers(),
}) async {
  if (!TokenStore.instance.hasToken) {
    handlers.onError?.call('Not signed in');
    return;
  }

  Response<ResponseBody> res;
  try {
    res = await dio.post<ResponseBody>(
      '/chat/conversations/$conversationId/messages',
      data: {'content': content},
      options: Options(
        responseType: ResponseType.stream,
        headers: {'Accept': 'text/event-stream'},
        // The panel shows the error itself — no generic toast on top of it.
        extra: {'silent': true},
      ),
      cancelToken: cancelToken,
    );
  } on DioException catch (e) {
    if (CancelToken.isCancel(e)) return;
    final response = e.response;
    if (response != null) {
      // The server answered with an error status: surface its message.
      handlers.onError?.call(await _errorMessageOf(response, response.statusCode ?? 0));
    } else {
      handlers.onError?.call('Network error');
    }
    return;
  }

  final status = res.statusCode ?? 0;
  if (status < 200 || status >= 300 || res.data == null) {
    handlers.onError?.call(await _errorMessageOf(res, status));
    return;
  }

  // utf8.decoder in chunked (bound) mode stitches multi-byte chars split
  // across network chunks — same guarantee TextDecoder({stream:true}) gives.
  final Stream<String> text = utf8.decoder.bind(res.data!.stream);
  var buf = '';

  // Parse whatever complete events currently sit in `buf`, leaving the partial
  // tail behind for the next chunk. The `[DONE]` terminator needs no action.
  void drain() {
    final split = extractSseEvents(buf);
    buf = split.rest;
    for (final event in split.events) {
      final payload = sseEventData(event);
      if (payload == null) continue; // comment / heartbeat with no data line
      final parsed = parseSsePayload(payload);
      if (parsed.done || parsed.json == null) continue;
      _dispatch(parsed.json!, handlers);
    }
  }

  try {
    await for (final piece in text) {
      buf += piece;
      drain();
    }
    // A final event that arrived without a trailing blank line must not be lost.
    if (buf.trim().isNotEmpty) {
      final payload = sseEventData(buf);
      if (payload != null) {
        final parsed = parseSsePayload(payload);
        if (!parsed.done && parsed.json != null) _dispatch(parsed.json!, handlers);
      }
    }
  } catch (e) {
    if (e is DioException && CancelToken.isCancel(e)) return;
    handlers.onError?.call('Stream interrupted');
  }
}
