import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/nutrition.dart';
import '../../../state/nutrition_provider.dart';
import 'dw_widgets.dart';

/// Debounced exercise search. Ported from `ExerciseSearchBox.tsx` — like the food
/// search, the results open inline beneath the field, and only appear once there
/// is something to show.
class ExerciseSearchBox extends ConsumerStatefulWidget {
  final ValueChanged<WorkoutItem> onSelect;
  const ExerciseSearchBox({super.key, required this.onSelect});

  @override
  ConsumerState<ExerciseSearchBox> createState() => _ExerciseSearchBoxState();
}

class _ExerciseSearchBoxState extends ConsumerState<ExerciseSearchBox> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  Timer? _blurClose;
  int _requestId = 0;

  List<WorkoutItem> _results = const [];
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _blurClose?.cancel();
    _focus.removeListener(_onFocus);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus) {
      _blurClose?.cancel();
      setState(() => _isOpen = true);
    } else {
      _blurClose = Timer(const Duration(milliseconds: 150), () {
        if (mounted) setState(() => _isOpen = false);
      });
    }
  }

  void _onChanged(String value) {
    setState(() => _isOpen = true);
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      _requestId++;
      setState(() => _results = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      final id = ++_requestId;
      try {
        final items = await ref.read(nutritionServiceProvider).searchExercises(value);
        if (mounted && id == _requestId) setState(() => _results = items);
      } catch (_) {
        if (mounted && id == _requestId) setState(() => _results = const []);
      }
    });
  }

  void _select(WorkoutItem ex) {
    widget.onSelect(ex);
    _controller.clear();
    _requestId++;
    setState(() {
      _results = const [];
      _isOpen = false;
    });
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DwSearchInput(
          controller: _controller,
          focusNode: _focus,
          hint: 'Search exercises — e.g. "running", "bench press", "yoga"',
          onChanged: _onChanged,
        ),
        if (_isOpen && _controller.text.trim().isNotEmpty && _results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 288),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 15, offset: const Offset(0, 10)),
                BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 6, offset: const Offset(0, 4)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final ex in _results)
                    InkWell(
                      onTap: () => _select(ex),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            if ((ex.icon ?? '').isNotEmpty) ...[
                              Text(ex.icon!, style: const TextStyle(fontSize: 14)),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                ex.name,
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.text),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(ex.category ?? '', style: TextStyle(fontSize: 12, color: c.textTertiary)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
