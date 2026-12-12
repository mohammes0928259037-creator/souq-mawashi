import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/libya.dart';
import '../models/listing.dart';
import '../state/app_state.dart';
import '../utils/digits_formatter.dart';
import '../utils/image_store.dart';
import '../widgets/city_picker.dart';
import '../widgets/listing_image.dart';
import 'login_screen.dart';

const int maxImages = 6;

/// يفتح شاشة إضافة إعلان بعد التأكد من تسجيل الدخول.
Future<void> openAddListing(BuildContext context) async {
  if (!await ensureLoggedIn(context)) return;
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const AddListingScreen()),
  );
}

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key, this.editing});

  /// الإعلان المراد تعديله، أو null لإعلان جديد.
  final Listing? editing;

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _breed;
  late final TextEditingController _years;
  late final TextEditingController _months;
  late final TextEditingController _quantity;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _phone;
  late final TextEditingController _city;

  AnimalCategory _category = AnimalCategory.sheep;
  Gender _gender = Gender.male;
  PriceType _priceType = PriceType.perHead;
  bool _whatsApp = true;
  List<String> _images = [];
  bool _saving = false;

  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final user = context.read<AppState>().user;
    _title = TextEditingController(text: e?.title ?? '');
    _breed = TextEditingController(text: e?.breed ?? '');
    _years = TextEditingController(
        text: e == null ? '' : (e.ageMonths ~/ 12).toString());
    _months = TextEditingController(
        text: e == null ? '' : (e.ageMonths % 12).toString());
    _quantity = TextEditingController(text: e?.quantity.toString() ?? '1');
    _price = TextEditingController(text: e?.price.round().toString() ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _phone = TextEditingController(text: e?.sellerPhone ?? user?.phone ?? '');
    _city = TextEditingController(text: e?.city ?? '');
    if (e != null) {
      _category = e.category;
      _gender = e.gender;
      _priceType = e.priceType;
      _whatsApp = e.hasWhatsApp;
      _images = List.of(e.images);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _breed,
      _years,
      _months,
      _quantity,
      _price,
      _description,
      _phone,
      _city,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addImages() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('اختيار من المعرض'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('التقاط صورة بالكاميرا'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final remaining = maxImages - _images.length;
      if (source == 'gallery') {
        final picked = await ImageStore.pickFromGallery(max: remaining);
        if (picked.isNotEmpty) setState(() => _images.addAll(picked));
      } else {
        final p = await ImageStore.pickFromCamera();
        if (p != null) setState(() => _images.add(p));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر إضافة الصورة، تحقق من الأذونات')),
      );
    }
  }

  Future<void> _pickCity() async {
    final r = await showCityPicker(context, selected: _city.text);
    if (r != null && r != allCitiesValue) setState(() => _city.text = r);
  }

  int _int(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final state = context.read<AppState>();
    final user = state.user;
    if (user == null) return;

    setState(() => _saving = true);
    final e = widget.editing;
    final listing = Listing(
      id: e?.id ?? '${user.id}_${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      category: _category,
      breed: _breed.text.trim(),
      gender: _gender,
      ageMonths: _int(_years) * 12 + _int(_months),
      quantity: _int(_quantity),
      price: _int(_price).toDouble(),
      priceType: _priceType,
      city: _city.text,
      description: _description.text.trim(),
      images: List.of(_images),
      sellerId: e?.sellerId ?? user.id,
      sellerName: e?.sellerName ?? user.name,
      sellerPhone: normalizeLibyanPhone(_phone.text)!,
      hasWhatsApp: _whatsApp,
      createdAt: e?.createdAt ?? DateTime.now(),
    );

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.saveListing(listing);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(
        content: Text('تعذّر حفظ الإعلان، تأكد من اتصالك بالإنترنت وحاول مجدداً'),
      ));
      return;
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(
      content: Text(_isEdit ? 'تم حفظ التعديلات' : 'تم نشر إعلانك بنجاح 🎉'),
    ));
  }

  InputDecoration _dec(String label, {String? hint, Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffix,
        border: const OutlineInputBorder(),
      );

  String? _required(String? v, String msg) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget section(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(text, style: theme.textTheme.titleMedium),
        );

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'تعديل الإعلان' : 'إعلان جديد')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            section('الصور (حتى $maxImages)'),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  if (_images.length < maxImages)
                    _AddPhotoTile(onTap: _addImages),
                  for (var i = 0; i < _images.length; i++)
                    _PhotoThumb(
                      path: _images[i],
                      isCover: i == 0,
                      onRemove: () => setState(() => _images.removeAt(i)),
                    ),
                ],
              ),
            ),
            Text(
              'الصور الواضحة تجذب مشترين أكثر. أول صورة هي صورة الغلاف.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
            section('نوع الماشية'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in AnimalCategory.values)
                  ChoiceChip(
                    label: Text('${c.emoji} ${c.label}'),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            section('معلومات الإعلان'),
            TextFormField(
              controller: _title,
              maxLength: 60,
              decoration: _dec('عنوان الإعلان', hint: 'مثال: خرفان برقي للعيد'),
              validator: (v) => _required(v, 'اكتب عنواناً للإعلان'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _breed,
              decoration: _dec('السلالة (اختياري)', hint: 'برقي، عربي، مغاتير...'),
            ),
            const SizedBox(height: 16),
            Text('الجنس', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 6),
            SegmentedButton<Gender>(
              segments: [
                for (final g in Gender.values)
                  ButtonSegment(value: g, label: Text(g.label)),
              ],
              selected: {_gender},
              onSelectionChanged: (s) => setState(() => _gender = s.first),
            ),
            const SizedBox(height: 16),
            Text('العمر', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _years,
                    keyboardType: TextInputType.number,
                    inputFormatters: [DigitsOnlyFormatter()],
                    decoration: _dec('سنوات'),
                    validator: (v) {
                      if (_int(_years) == 0 && _int(_months) == 0) {
                        return 'أدخل العمر';
                      }
                      if (_int(_years) > 40) return 'غير منطقي';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _months,
                    keyboardType: TextInputType.number,
                    inputFormatters: [DigitsOnlyFormatter()],
                    decoration: _dec('أشهر'),
                    validator: (v) =>
                        _int(_months) > 11 ? 'من 0 إلى 11' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _quantity,
              keyboardType: TextInputType.number,
              inputFormatters: [DigitsOnlyFormatter()],
              decoration: _dec('العدد (رأس)'),
              validator: (v) => _int(_quantity) < 1 ? 'العدد رأس واحد على الأقل' : null,
            ),
            section('السعر'),
            SegmentedButton<PriceType>(
              segments: [
                for (final p in PriceType.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {_priceType},
              onSelectionChanged: (s) => setState(() => _priceType = s.first),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              inputFormatters: [DigitsOnlyFormatter()],
              decoration: InputDecoration(
                labelText: _priceType == PriceType.perHead
                    ? 'سعر الرأس'
                    : 'سعر المجموعة كاملة',
                suffixText: currency,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => _int(_price) < 1 ? 'أدخل السعر' : null,
            ),
            section('الموقع والتواصل'),
            TextFormField(
              controller: _city,
              readOnly: true,
              onTap: _pickCity,
              decoration: _dec(
                'المدينة',
                suffix: const Icon(Icons.arrow_drop_down),
              ),
              validator: (v) => _required(v, 'اختر المدينة'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: _dec('رقم الهاتف للتواصل', hint: '09X XXX XXXX'),
              validator: (v) => normalizeLibyanPhone(v ?? '') == null
                  ? 'أدخل رقم ليبيا صحيحاً، مثل 0912345678'
                  : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('هذا الرقم عليه واتساب'),
              value: _whatsApp,
              onChanged: (v) => setState(() => _whatsApp = v),
            ),
            section('الوصف'),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              maxLength: 600,
              decoration: _dec(
                'وصف الماشية',
                hint: 'الحالة الصحية، التطعيمات، طريقة التربية، الوزن التقريبي...',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_isEdit ? Icons.save_outlined : Icons.campaign_outlined),
              label: Text(_isEdit ? 'حفظ التعديلات' : 'نشر الإعلان'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 96,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.primary, width: 1.5),
            color: scheme.primaryContainer,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined, color: scheme.primary),
              const SizedBox(height: 4),
              Text('أضف صورة',
                  style: TextStyle(color: scheme.primary, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({
    required this.path,
    required this.isCover,
    required this.onRemove,
  });

  final String path;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 96,
          child: Stack(
            fit: StackFit.expand,
            children: [
              listingPhoto(
                path,
                error: const ColoredBox(color: Colors.black12),
              ),
              PositionedDirectional(
                top: 4,
                end: 4,
                child: InkWell(
                  onTap: onRemove,
                  child: const CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.black54,
                    child: Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
              if (isCover)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: Colors.black54,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: const Text(
                      'الغلاف',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
