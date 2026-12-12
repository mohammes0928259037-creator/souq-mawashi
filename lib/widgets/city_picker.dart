import 'package:flutter/material.dart';

import '../data/libya.dart';

/// قيمة خاصة تُعاد عند اختيار "كل المدن".
const String allCitiesValue = '__all__';

/// يفتح قائمة المدن الليبية مع بحث. يعيد اسم المدينة، أو [allCitiesValue]،
/// أو null إن أُغلقت القائمة دون اختيار.
Future<String?> showCityPicker(
  BuildContext context, {
  String? selected,
  bool allowAll = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _CityPickerSheet(selected: selected, allowAll: allowAll),
  );
}

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet({required this.selected, required this.allowAll});

  final String? selected;
  final bool allowAll;

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final cities =
        libyanCities.where((c) => _q.isEmpty || c.contains(_q)).toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: false,
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: const InputDecoration(
                hintText: 'ابحث عن مدينة',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (widget.allowAll && _q.isEmpty)
                  ListTile(
                    leading: const Icon(Icons.public),
                    title: const Text('كل المدن'),
                    trailing:
                        widget.selected == null ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.pop(context, allCitiesValue),
                  ),
                for (final c in cities)
                  ListTile(
                    leading: const Icon(Icons.location_city_outlined),
                    title: Text(c),
                    trailing:
                        widget.selected == c ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.pop(context, c),
                  ),
                if (cities.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('لا توجد مدينة بهذا الاسم')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
