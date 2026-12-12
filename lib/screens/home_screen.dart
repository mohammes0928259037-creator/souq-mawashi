import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/listing.dart';
import '../state/app_state.dart';
import '../state/listing_filter.dart';
import '../widgets/empty_state.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/listing_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ListingFilter _filter = const ListingFilter();
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    final r = await showFilterSheet(context, _filter);
    if (r != null) setState(() => _filter = r);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppState>();
    final results = state.search(_filter);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'سوق المواشي 🐑',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        onChanged: (v) =>
                            setState(() => _filter = _filter.copyWith(query: v)),
                        decoration: InputDecoration(
                          hintText: 'ابحث: خرفان، إبل، برقي...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchCtrl.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() =>
                                        _filter = _filter.copyWith(query: ''));
                                  },
                                ),
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'تصفية',
                      onPressed: _openFilters,
                      icon: Badge(
                        isLabelVisible: _filter.advancedCount > 0,
                        label: Text('${_filter.advancedCount}'),
                        child: const Icon(Icons.tune),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  children: [
                    _CategoryChip(
                      label: 'الكل',
                      selected: _filter.category == null,
                      onTap: () => setState(
                          () => _filter = _filter.copyWith(category: null)),
                    ),
                    for (final c in AnimalCategory.values)
                      _CategoryChip(
                        label: '${c.emoji} ${c.label}',
                        selected: _filter.category == c,
                        onTap: () => setState(
                            () => _filter = _filter.copyWith(category: c)),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Row(
                  children: [
                    Text(
                      '${results.length} إعلان',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.outline),
                    ),
                    if (_filter.city != null) ...[
                      const SizedBox(width: 8),
                      InputChip(
                        label: Text(_filter.city!),
                        visualDensity: VisualDensity.compact,
                        onDeleted: () => setState(
                            () => _filter = _filter.copyWith(city: null)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (state.loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.loadError != null && state.listings.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.wifi_off,
                  title: state.loadError!,
                  subtitle: 'اسحب للأسفل أو اضغط للمحاولة مجدداً',
                  action: FilledButton(
                    onPressed: state.refresh,
                    child: const Text('حاول مجدداً'),
                  ),
                ),
              )
            else if (state.listings.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'لا توجد إعلانات بعد',
                  subtitle: 'كن أول من يعرض ماشيته للبيع!',
                ),
              )
            else if (results.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.search_off,
                  title: 'لا توجد إعلانات مطابقة',
                  subtitle: 'جرّب تغيير كلمات البحث أو إزالة بعض الفلاتر',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => ListingCard(listing: results[i]),
                    childCount: results.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
