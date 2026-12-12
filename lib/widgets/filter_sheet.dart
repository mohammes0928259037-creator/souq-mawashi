import 'package:flutter/material.dart';

import '../data/libya.dart';
import '../state/listing_filter.dart';
import '../utils/digits_formatter.dart';
import 'city_picker.dart';

/// نافذة التصفية المتقدمة: المدينة، نطاق السعر، الترتيب.
Future<ListingFilter?> showFilterSheet(
  BuildContext context,
  ListingFilter current,
) {
  return showModalBottomSheet<ListingFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _FilterSheet(initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final ListingFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _city = widget.initial.city;
  late SortOption _sort = widget.initial.sort;
  late final _minCtrl = TextEditingController(
      text: widget.initial.minPrice?.round().toString() ?? '');
  late final _maxCtrl = TextEditingController(
      text: widget.initial.maxPrice?.round().toString() ?? '');

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  double? _parse(String s) {
    final v = double.tryParse(s.trim());
    return (v == null || v <= 0) ? null : v;
  }

  void _apply() {
    var min = _parse(_minCtrl.text);
    var max = _parse(_maxCtrl.text);
    if (min != null && max != null && min > max) {
      final t = min;
      min = max;
      max = t;
    }
    Navigator.pop(
      context,
      widget.initial.copyWith(
        city: _city,
        minPrice: min,
        maxPrice: max,
        sort: _sort,
      ),
    );
  }

  void _reset() {
    Navigator.pop(
      context,
      widget.initial.copyWith(
        city: null,
        minPrice: null,
        maxPrice: null,
        sort: SortOption.newest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('تصفية النتائج', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          Text('المدينة', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.all(14),
            ),
            icon: const Icon(Icons.location_on_outlined),
            label: Text(_city ?? 'كل المدن'),
            onPressed: () async {
              final r =
                  await showCityPicker(context, selected: _city, allowAll: true);
              if (r == null) return;
              setState(() => _city = r == allCitiesValue ? null : r);
            },
          ),
          const SizedBox(height: 16),
          Text('السعر ($currency)', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [DigitsOnlyFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'من',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [DigitsOnlyFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'إلى',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('الترتيب', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final s in SortOption.values)
                ChoiceChip(
                  label: Text(s.label),
                  selected: _sort == s,
                  onSelected: (_) => setState(() => _sort = s),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _reset,
                  child: const Text('إعادة تعيين'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _apply,
                  child: const Text('عرض النتائج'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
