import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/nutrition.dart';
import '../../../state/nutrition_provider.dart';
import 'dw_widgets.dart';

/// Debounced, typo-tolerant food search against the server. Ported from
/// `FoodSearchBox.tsx`. The results open directly under the field (inline,
/// pushing the content below down) rather than floating over it, which suits a
/// scrolling phone screen with the keyboard up.
class FoodSearchBox extends ConsumerStatefulWidget {
  final DietType? dietType;
  final ValueChanged<FoodItem> onSelect;
  final String? placeholder;

  const FoodSearchBox({super.key, required this.dietType, required this.onSelect, this.placeholder});

  @override
  ConsumerState<FoodSearchBox> createState() => _FoodSearchBoxState();
}

class _FoodSearchBoxState extends ConsumerState<FoodSearchBox> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  Timer? _blurClose;
  int _requestId = 0;

  List<FoodItem> _results = const [];
  bool _isSearching = false;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant FoodSearchBox old) {
    super.didUpdateWidget(old);
    // The effect depends on the diet type too: re-run the search when it changes.
    if (old.dietType != widget.dietType && _controller.text.trim().isNotEmpty) _search();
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
      // Let a tap on a result land before the list closes (`setTimeout 150`).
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
      setState(() {
        _results = const [];
        _isSearching = false;
      });
      return;
    }
    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 250), _search);
  }

  Future<void> _search() async {
    final query = _controller.text;
    if (query.trim().isEmpty) return;
    final id = ++_requestId;
    if (mounted) setState(() => _isSearching = true);
    try {
      final foods = await ref.read(nutritionServiceProvider).searchFoods(query, widget.dietType);
      if (mounted && id == _requestId) setState(() => _results = foods);
    } catch (_) {
      if (mounted && id == _requestId) setState(() => _results = const []);
    } finally {
      if (mounted && id == _requestId) setState(() => _isSearching = false);
    }
  }

  void _select(FoodItem food) {
    widget.onSelect(food);
    _controller.clear();
    _requestId++;
    setState(() {
      _results = const [];
      _isSearching = false;
      _isOpen = false;
    });
    // Drop the keyboard so the chosen food's quantity panel is in view.
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final query = _controller.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DwSearchInput(
          controller: _controller,
          focusNode: _focus,
          hint: widget.placeholder ?? 'Search foods — e.g. "biryani", "idli", "chiken"',
          onChanged: _onChanged,
        ),
        if (_isOpen && query.trim().isNotEmpty)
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
                  if (_isSearching)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('Searching…', style: TextStyle(fontSize: 14, color: c.textTertiary)),
                    ),
                  if (!_isSearching && _results.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('No foods found for "$query"', style: TextStyle(fontSize: 14, color: c.textTertiary)),
                    ),
                  for (final food in _results)
                    InkWell(
                      onTap: () => _select(food),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  text: food.name,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.text),
                                  children: [
                                    const WidgetSpan(child: SizedBox(width: 8)),
                                    TextSpan(
                                      text: food.category,
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: c.textTertiary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (food.isEstimated)
                              Text('EST.', style: TextStyle(fontSize: 10, color: c.textTertiary)),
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
