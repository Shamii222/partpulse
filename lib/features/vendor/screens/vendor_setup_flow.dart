import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/core/keyboard.dart';
import 'package:partpulse/data/models.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/common.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'setup_complete_screen.dart';

/// 4-step vendor store setup. Also used to EDIT the store ([editMode]).
/// After verification, business name / WhatsApp / city / shop address are
/// shown locked (the server enforces the same rule).
class VendorSetupFlow extends StatefulWidget {
  final bool editMode;
  const VendorSetupFlow({super.key, this.editMode = false});

  @override
  State<VendorSetupFlow> createState() => _VendorSetupFlowState();
}

class _VendorSetupFlowState extends State<VendorSetupFlow> {
  final _pageController = PageController();
  int _step = 1;

  // Step 1
  final _businessName = TextEditingController();
  String _businessType = kBusinessTypes.first;
  int? _yearsInBusiness;
  final _whatsapp = TextEditingController();
  // Step 2 — each group has its OWN value (fixes "one choice removes the other")
  String? _city;
  final _market = TextEditingController();
  final _shopAddress = TextEditingController();
  DeliveryRadius _deliveryRadius = DeliveryRadius.local;
  String _deliveryTime = kDeliveryTimes[1];
  // Step 3
  final Set<String> _categories = {};
  final Set<String> _brands = {};
  // Step 4
  String _inventorySize = kInventorySizes[1];
  final Set<PartCondition> _conditions = {PartCondition.newPart};
  DocumentType _docType = DocumentType.fbrNtn;
  PlatformFile? _docFile;

  bool get _locked => context.read<AppState>().vendorStore?.contactLocked ?? false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final s = state.vendorStore?.details;
    if (s != null) {
      _businessName.text = s.businessName;
      _businessType = kBusinessTypes.contains(s.businessType) ? s.businessType : kBusinessTypes.first;
      if (s.establishedYear != null) {
        final y = DateTime.now().year - s.establishedYear!;
        _yearsInBusiness = [15, 10, 5, 3, 1].firstWhere((v) => y >= v, orElse: () => 1);
      }
      _whatsapp.text = (state.country.code == 'PK' && s.whatsapp.startsWith('+92'))
          ? '0${s.whatsapp.substring(3)}'
          : s.whatsapp;
      _city = state.country.cities.contains(s.city) ? s.city : null;
      _market.text = s.market;
      _shopAddress.text = s.shopAddress;
      _deliveryRadius = s.deliveryRadius;
      _deliveryTime = kDeliveryTimes.contains(s.deliveryTime) ? s.deliveryTime : kDeliveryTimes[1];
      _categories.addAll(s.categories);
      _brands.addAll(s.brands);
      _inventorySize = kInventorySizes.contains(s.inventorySize) ? s.inventorySize : kInventorySizes[1];
      _conditions
        ..clear()
        ..addAll(s.conditions.isEmpty ? {PartCondition.newPart} : s.conditions);
    } else {
      // New store: default city & address from the user profile.
      final p = state.profile;
      _city = state.country.cities.contains(p?.city) ? p?.city : null;
      _shopAddress.text = p?.address ?? '';
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _businessName.dispose();
    _whatsapp.dispose();
    _market.dispose();
    _shopAddress.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    hideKeyboard();
    setState(() => _step = step);
    _pageController.animateToPage(step - 1, duration: const Duration(milliseconds: 280), curve: Curves.easeInOut);
  }

  bool get _step1Valid =>
      _businessName.text.trim().length >= 2 && _whatsapp.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 10;
  bool get _step2Valid => _city != null && _shopAddress.text.trim().length >= 6;
  bool get _step3Valid => _categories.isNotEmpty;
  bool get _hasApprovedOrPendingDoc =>
      context.read<AppState>().vendorDocs.any((d) => d.status == 'approved' || d.status == 'pending');
  bool get _step4Valid => _conditions.isNotEmpty && (_docFile != null || _hasApprovedOrPendingDoc);

  Future<void> _pickDocument() async {
    hideKeyboard();
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final f = res.files.single;
      if (f.bytes == null) {
        if (mounted) showInfo(context, 'Could not read the file. Please pick it again.');
        return;
      }
      if (f.size > 10 * 1024 * 1024) {
        if (mounted) showInfo(context, 'File is too large (max 10 MB).');
        return;
      }
      setState(() => _docFile = f);
    } catch (e) {
      if (mounted) showInfo(context, 'Could not open files: $e');
    }
  }

  Future<void> _finish() async {
    final state = context.read<AppState>();
    final input = VendorStoreInput(
      businessName: _businessName.text,
      businessType: _businessType,
      establishedYear: _yearsInBusiness == null ? null : DateTime.now().year - _yearsInBusiness!,
      whatsapp: _whatsapp.text,
      market: _market.text,
      city: _city ?? '',
      shopAddress: _shopAddress.text,
      deliveryRadius: _deliveryRadius,
      deliveryTime: _deliveryTime,
      inventorySize: _inventorySize,
      conditions: _conditions,
      categories: _categories,
      brands: _brands,
    );
    final file = _docFile;
    final ok = await runBusy(context, () async {
      await state.saveVendorStore(input);
      if (file != null) {
        await state.uploadVendorDocument(_docType, file.name, Uint8List.fromList(file.bytes!));
      }
    });
    if (!ok || !mounted) return;
    if (widget.editMode) {
      Navigator.of(context).pop();
      showInfo(context, 'Store updated');
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SetupCompleteScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>(); // rebuild when docs/store change
    return PopScope(
      canPop: _step == 1,
      onPopInvokedWithResult: (didPop, _) {
        hideKeyboard();
        if (!didPop) _goTo(_step - 1); // swipe-back goes to previous step
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          title: Text(widget.editMode ? 'Edit Store' : 'Vendor Setup'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              if (_step == 1) {
                Navigator.of(context).maybePop();
              } else {
                _goTo(_step - 1);
              }
            },
          ),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
            child: StepProgress(total: 4, current: _step),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Step $_step of 4',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text3)),
              Text(const ['Business Info', 'Location', 'Specialization', 'Inventory & Trust'][_step - 1],
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accent)),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [_step1(), _step2(), _step3(), _step4()],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _page({required String title, required String subtitle, required List<Widget> children, required Widget footer}) =>
      ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(fontSize: 14, color: AppColors.text3)),
          const SizedBox(height: 22),
          ...children,
          const SizedBox(height: 28),
          footer,
        ],
      );

  Widget _nav({required VoidCallback? onNext, String label = 'Continue', IconData? icon, bool back = true}) => Row(
        children: [
          if (back) ...[
            Expanded(
              child: OutlinedButton(onPressed: () => _goTo(_step - 1), child: const Text('Back')),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(flex: 2, child: PrimaryButton(label: label, icon: icon, onPressed: onNext)),
        ],
      );

  Widget _chips<T>(List<T> items, bool Function(T) isSelected, void Function(T) onTap, String Function(T) label) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: items
            .map((i) => SelectableChip(label: label(i), selected: isSelected(i), onTap: () => setState(() => onTap(i))))
            .toList(),
      );

  // ---------------------------------------------------------------- step 1
  Widget _step1() => _page(
        title: 'Tell customers who you are',
        subtitle: 'Your store name is shown only after a customer accepts your bid.',
        children: [
          if (_locked)
            LockedValue(label: 'Business name', value: _businessName.text, hint: 'Locked after verification')
          else ...[
            const FieldLabel('Business name', required: true),
            AppInput(controller: _businessName, hint: 'e.g. AutoPlus Parts', onChanged: (_) => setState(() {})),
            const SizedBox(height: 18),
          ],
          const FieldLabel('Business type', required: true),
          _chips<String>(kBusinessTypes, (t) => _businessType == t, (t) => _businessType = t, (t) => t),
          const SizedBox(height: 18),
          const FieldLabel('Years in business'),
          _chips<int>(const [1, 3, 5, 10, 15], (y) => _yearsInBusiness == y, (y) => _yearsInBusiness = y, (y) => '$y+'),
          const SizedBox(height: 18),
          if (_locked)
            LockedValue(label: 'WhatsApp business number', value: _whatsapp.text, hint: 'Locked after verification')
          else ...[
            const FieldLabel('WhatsApp business number', required: true),
            AppInput(
              controller: _whatsapp,
              hint: context.read<AppState>().country.phoneHint,
              keyboardType: TextInputType.phone,
              action: TextInputAction.done,
              onChanged: (_) => setState(() {}),
            ),
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Customers use this to message you after accepting your bid.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.text3)),
            ),
          ],
        ],
        footer: _nav(onNext: _step1Valid ? () => _goTo(2) : null, back: false),
      );

  // ---------------------------------------------------------------- step 2
  Widget _step2() => _page(
        title: 'Where do you operate?',
        subtitle: 'Used to match you with nearby requests. Address is hidden until a bid is accepted.',
        children: [
          const FieldLabel('City', required: true),
          AppDropdown<String>(
            value: _city,
            items: context.read<AppState>().country.cities,
            hint: 'Select city',
            labelOf: (c) => c,
            onChanged: _locked ? null : (v) => setState(() => _city = v),
          ),
          const SizedBox(height: 18),
          const FieldLabel('Market / area'),
          AppInput(controller: _market, hint: 'e.g. Plaza market, Akbari mandi', enabled: !_locked),
          const SizedBox(height: 18),
          if (_locked)
            LockedValue(label: 'Shop address', value: _shopAddress.text, hint: 'Locked after verification')
          else ...[
            const FieldLabel('Shop address', required: true),
            AppInput(
              controller: _shopAddress,
              hint: 'Shop no., building, street',
              maxLines: 2,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 18),
          ],
          const FieldLabel('Delivery radius', required: true),
          _chips<DeliveryRadius>(DeliveryRadius.values, (r) => _deliveryRadius == r, (r) => _deliveryRadius = r,
              (r) => r.label),
          const SizedBox(height: 18),
          const FieldLabel('Average delivery time', required: true),
          _chips<String>(kDeliveryTimes, (t) => _deliveryTime == t, (t) => _deliveryTime = t, (t) => t),
        ],
        footer: _nav(onNext: _step2Valid ? () => _goTo(3) : null),
      );

  // ---------------------------------------------------------------- step 3
  Widget _step3() => _page(
        title: 'What do you specialize in?',
        subtitle: 'You will only see requests for these categories and brands.',
        children: [
          const FieldLabel('Part categories', required: true),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kPartCategories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (_, i) {
              final c = kPartCategories[i];
              final sel = _categories.contains(c.name);
              return CategoryTile(
                category: c,
                selected: sel,
                onTap: () => setState(() => sel ? _categories.remove(c.name) : _categories.add(c.name)),
              );
            },
          ),
          const SizedBox(height: 18),
          const FieldLabel('Vehicle brands (leave empty for all brands)'),
          _chips<String>(kVehicleBrands, (b) => _brands.contains(b),
              (b) => _brands.contains(b) ? _brands.remove(b) : _brands.add(b), (b) => b),
        ],
        footer: _nav(onNext: _step3Valid ? () => _goTo(4) : null),
      );

  // ---------------------------------------------------------------- step 4
  Widget _step4() {
    final docs = context.read<AppState>().vendorDocs;
    return _page(
      title: 'Inventory & trust',
      subtitle: 'Your store goes live after our team verifies your business document.',
      children: [
        const FieldLabel('Inventory size', required: true),
        _chips<String>(kInventorySizes, (s) => _inventorySize == s, (s) => _inventorySize = s, (s) => s),
        const SizedBox(height: 18),
        const FieldLabel('Conditions you sell', required: true),
        _chips<PartCondition>(
          const [PartCondition.newPart, PartCondition.used, PartCondition.reconditioned],
          (c) => _conditions.contains(c),
          (c) => _conditions.contains(c) ? _conditions.remove(c) : _conditions.add(c),
          (c) => c.label,
        ),
        const SizedBox(height: 22),
        FieldLabel('Business registration document', required: !_hasApprovedOrPendingDoc),
        if (docs.isNotEmpty)
          ...docs.map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Icon(
                    d.status == 'approved'
                        ? Icons.verified_rounded
                        : d.status == 'rejected'
                            ? Icons.cancel_outlined
                            : Icons.hourglass_top_rounded,
                    size: 18,
                    color: d.status == 'approved'
                        ? AppColors.green
                        : d.status == 'rejected'
                            ? AppColors.red
                            : AppColors.yellow,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${d.type.label} — ${d.status}',
                        style: TextStyle(fontSize: 12.5, color: AppColors.text2)),
                  ),
                ]),
              )),
        AppDropdown<DocumentType>(
          value: _docType,
          items: DocumentType.values,
          hint: 'Document type',
          labelOf: (d) => d.label,
          onChanged: (v) => setState(() => _docType = v ?? _docType),
        ),
        const SizedBox(height: 10),
        Material(
          color: _docFile != null ? AppColors.accentTint : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _pickDocument,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _docFile != null ? AppColors.accent : AppColors.border),
              ),
              child: Row(children: [
                Icon(_docFile != null ? Icons.description_rounded : Icons.upload_file_rounded,
                    color: _docFile != null ? AppColors.accent : AppColors.text3),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _docFile != null
                        ? '${_docFile!.name} (${(_docFile!.size / 1024).ceil()} KB) — tap to change'
                        : 'Upload from phone (PDF, JPG or PNG, max 10 MB)',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _docFile != null ? AppColors.accentDim : AppColors.text2),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Accepted: FBR NTN / sales-tax certificate, SECP certificate, Chamber of Commerce membership, '
            'market association / authority NOC, or trade licence (outside Pakistan: your local trade licence).',
            style: TextStyle(fontSize: 11.5, color: AppColors.text3, height: 1.35),
          ),
        ),
      ],
      footer: _nav(
        onNext: _step4Valid ? _finish : null,
        label: widget.editMode ? 'Save' : 'Launch My Shop',
        icon: widget.editMode ? Icons.save_rounded : Icons.storefront_rounded,
      ),
    );
  }
}
