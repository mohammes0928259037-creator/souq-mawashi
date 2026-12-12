import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/libya.dart';
import '../models/listing.dart';
import '../state/app_state.dart';
import '../utils/format.dart';
import '../widgets/listing_image.dart';
import 'add_listing_screen.dart';
import 'login_screen.dart';

const _reportReasons = [
  'إعلان وهمي أو احتيال',
  'معلومات أو سعر مضلل',
  'محتوى أو صور غير لائقة',
  'ليس إعلان ماشية',
  'سبب آخر',
];

class ListingDetailsScreen extends StatefulWidget {
  const ListingDetailsScreen({super.key, required this.listingId});

  final String listingId;

  @override
  State<ListingDetailsScreen> createState() => _ListingDetailsScreenState();
}

class _ListingDetailsScreenState extends State<ListingDetailsScreen> {
  int _page = 0;

  Future<void> _launch(Uri uri, String failMessage) async {
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(failMessage)));
    }
  }

  void _call(Listing l) =>
      _launch(Uri(scheme: 'tel', path: l.sellerPhone), 'تعذّر فتح الاتصال');

  void _whatsApp(Listing l) {
    final text = 'السلام عليكم، أنا مهتم بإعلانك "${l.title}" في سوق المواشي.';
    final uri = Uri.parse(
      'https://wa.me/${toInternationalPhone(l.sellerPhone)}'
      '?text=${Uri.encodeComponent(text)}',
    );
    _launch(uri, 'تعذّر فتح واتساب');
  }

  Future<void> _delete(Listing l) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الإعلان؟'),
        content: const Text('سيتم حذف الإعلان نهائياً ولا يمكن التراجع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final state = context.read<AppState>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.deleteListing(l.id);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('تم حذف الإعلان')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('تعذّر حذف الإعلان، تأكد من اتصالك بالإنترنت')));
    }
  }

  Future<void> _report(Listing l) async {
    if (!await ensureLoggedIn(context) || !mounted) return;
    final reason = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('لماذا تبلّغ عن هذا الإعلان؟',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            for (final r in _reportReasons)
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(r),
                onTap: () => Navigator.pop(ctx, r),
              ),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AppState>().reportListing(l.id, reason);
      messenger.showSnackBar(const SnackBar(
          content: Text('شكراً، وصلنا بلاغك وسنراجع الإعلان')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('تعذّر إرسال البلاغ، حاول لاحقاً')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppState>();
    final l = state.byId(widget.listingId);

    if (l == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('هذا الإعلان لم يعد متوفراً')),
      );
    }

    final mine = state.isMine(l);
    final fav = state.isFavorite(l.id);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            actions: [
              IconButton(
                tooltip: fav ? 'إزالة من المفضلة' : 'أضف للمفضلة',
                onPressed: () => state.toggleFavorite(l.id),
                icon: Icon(
                  fav ? Icons.favorite : Icons.favorite_border,
                  color: fav ? Colors.red : null,
                ),
              ),
              if (mine)
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') {
                      Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => AddListingScreen(editing: l),
                      ));
                    } else if (v == 'delete') {
                      _delete(l);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('تعديل'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline, color: Colors.red),
                        title: Text('حذف', style: TextStyle(color: Colors.red)),
                      ),
                    ),
                  ],
                )
              else
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'report') _report(l);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'report',
                      child: ListTile(
                        leading: Icon(Icons.flag_outlined),
                        title: Text('إبلاغ عن الإعلان'),
                      ),
                    ),
                  ],
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(background: _gallery(l)),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.title,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 18, color: theme.colorScheme.outline),
                      const SizedBox(width: 4),
                      Text(l.city),
                      const SizedBox(width: 16),
                      Icon(Icons.schedule,
                          size: 18, color: theme.colorScheme.outline),
                      const SizedBox(width: 4),
                      Text(timeAgo(l.createdAt)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(TextSpan(children: [
                          TextSpan(
                            text: formatPrice(l.price),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(
                            text: '  ${l.priceType.label}',
                            style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer),
                          ),
                        ])),
                        if (l.priceType == PriceType.perHead &&
                            l.quantity > 1) ...[
                          const SizedBox(height: 4),
                          Text(
                            'الإجمالي لـ ${l.quantity} رأس: ${formatPrice(l.totalPrice)}',
                            style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('التفاصيل', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _InfoTile(
                          label: 'النوع',
                          value: '${l.category.emoji} ${l.category.label}'),
                      if (l.breed.isNotEmpty)
                        _InfoTile(label: 'السلالة', value: l.breed),
                      _InfoTile(label: 'الجنس', value: l.gender.label),
                      _InfoTile(label: 'العمر', value: ageLabel(l.ageMonths)),
                      _InfoTile(label: 'العدد', value: '${l.quantity} رأس'),
                    ],
                  ),
                  if (l.description.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('الوصف', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(l.description,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(height: 1.6)),
                  ],
                  const SizedBox(height: 20),
                  Text('البائع', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.surface,
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          l.sellerName.isNotEmpty ? l.sellerName[0] : '؟',
                        ),
                      ),
                      title: Text(l.sellerName),
                      subtitle: Text(
                        l.sellerPhone,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: theme.colorScheme.outline),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'نصيحة: عاين الماشية بنفسك قبل الدفع، ولا تحوّل أي مبلغ مقدماً.',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: mine
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50)),
                        onPressed: () => _call(l),
                        icon: const Icon(Icons.call),
                        label: const Text('اتصال'),
                      ),
                    ),
                    if (l.hasWhatsApp) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            backgroundColor: const Color(0xFF25D366),
                          ),
                          onPressed: () => _whatsApp(l),
                          icon: const Icon(Icons.chat),
                          label: const Text('واتساب'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _gallery(Listing l) {
    if (l.images.isEmpty) return ListingImage(listing: l, emojiSize: 110);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: l.images.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => ListingImage(listing: l, index: i),
        ),
        if (l.images.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < l.images.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _page ? Colors.white : Colors.white60,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 100),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(height: 2),
          Text(value,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
