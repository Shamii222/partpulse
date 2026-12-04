import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/core/keyboard.dart';
import 'package:partpulse/data/models.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/mock_data.dart';
import 'package:partpulse/widgets/common.dart';

class CreateRequestFlow extends StatefulWidget {
  const CreateRequestFlow({super.key});

  @override
  State<CreateRequestFlow> createState() => _CreateRequestFlowState();
}

class _CreateRequestFlowState extends State<CreateRequestFlow> {
  int _currentStep = 0;

  // Vehicle selection
  String? _selectedMake;
  String? _selectedModel;
  int? _selectedYear;
  String? _selectedTrim;
  String? _selectedEngine;

  // Part selection
  String? _selectedCategory;
  final _partSearchCtrl = TextEditingController();
  String? _selectedPart;
  List<String> _filteredParts = [];

  // Other fields
  PartCondition _condition = PartCondition.any;
  Urgency _urgency = Urgency.normal;
  String _zone = 'Nationwide';
  bool _submitting = false;

  List<String> get _availableModels =>
    _selectedMake != null ? (mockModels[_selectedMake] ?? []) : [];

  @override
  void initState() {
    super.initState();
    _filteredParts = mockPartSuggestions;
    _partSearchCtrl.addListener(_filterParts);
  }

  @override
  void dispose() {
    _partSearchCtrl.dispose();
    super.dispose();
  }

  void _filterParts() {
    final query = _partSearchCtrl.text.toLowerCase();
    setState(() {
      _filteredParts = mockPartSuggestions
          .where((part) => part.toLowerCase().contains(query))
          .toList();
    });
  }

  void _nextStep() {
    hideKeyboard();
    if (_currentStep == 0) {
      if (_selectedMake == null || _selectedModel == null || _selectedYear == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill in all vehicle details')),
        );
        return;
      }
    }
    setState(() => _currentStep++);
  }

  void _previousStep() {
    hideKeyboard();
    setState(() => _currentStep--);
  }

  Future<void> _submit() async {
    hideKeyboard();
    if (_selectedCategory == null || _selectedPart == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all part details')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<AppState>().createRequest(NewRequestInput(
            make: _selectedMake!,
            model: _selectedModel!,
            year: _selectedYear!,
            trim: _selectedTrim,
            engine: _selectedEngine,
            category: _selectedCategory!,
            partName: _selectedPart!,
            condition: _condition,
            urgency: _urgency,
            broadcastCity: _zone == 'Nationwide' ? null : _zone,
          ));
      if (!mounted) return;
      Navigator.of(context).pop();
      showInfo(context, 'Request posted! Matching vendors have 3 days to send quotes.');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        hideKeyboard();
        if (!didPop) _previousStep();
      },
      child: Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _currentStep == 0 ? 'Vehicle Details' : 'Part Details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: _currentStep == 0 ? () => Navigator.pop(context) : _previousStep,
        ),
      ),
      body: _currentStep == 0 ? _buildVehicleStep() : _buildPartStep(),
      ),
    );
  }

  // ============================================================
  // STEP 1: VEHICLE DETAILS
  // ============================================================
  Widget _buildVehicleStep() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vehicle Details',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
          ),
          const SizedBox(height: 16),

          // Make Selection (Searchable)
          _SearchableDropdown(
            label: 'Make *',
            value: _selectedMake,
            items: mockMakes,
            onChanged: (value) {
              setState(() {
                _selectedMake = value;
                _selectedModel = null;
              });
            },
          ),
          const SizedBox(height: 12),

          // Year Selection (Searchable)
          _SearchableDropdown(
            label: 'Year *',
            value: _selectedYear?.toString(),
            items: mockYears.map((y) => y.toString()).toList(),
            onChanged: (value) {
              setState(() => _selectedYear = value != null ? int.parse(value) : null);
            },
          ),
          const SizedBox(height: 12),

          // Model Selection (Cascading, Searchable)
          _SearchableDropdown(
            label: 'Model *',
            value: _selectedModel,
            items: _availableModels,
            enabled: _selectedMake != null,
            onChanged: _selectedMake != null
                ? (value) => setState(() => _selectedModel = value)
                : null,
          ),
          const SizedBox(height: 12),

          // Trim Selection (Searchable)
          _SearchableDropdown(
            label: 'Trim (Optional)',
            value: _selectedTrim,
            items: mockTrims,
            onChanged: (value) => setState(() => _selectedTrim = value),
          ),
          const SizedBox(height: 12),

          // Engine Selection (Searchable)
          _SearchableDropdown(
            label: 'Engine (Optional)',
            value: _selectedEngine,
            items: mockEngines,
            onChanged: (value) => setState(() => _selectedEngine = value),
          ),

          const SizedBox(height: 32),

          // Next Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                'Next: Part Details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STEP 2: PART DETAILS
  // ============================================================
  Widget _buildPartStep() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Part Information',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
          ),
          const SizedBox(height: 16),

          // Category Selection (Searchable)
          _SearchableDropdown(
            label: 'Category *',
            value: _selectedCategory,
            items: kPartCategories.map((c) => c.name).toList(),
            onChanged: (value) => setState(() => _selectedCategory = value),
          ),
          const SizedBox(height: 12),

          // Part Search with Autocomplete
          _SearchField(
            label: 'Part Name *',
            controller: _partSearchCtrl,
            hintText: 'Search and select a part...',
            suggestions: _filteredParts,
            selectedValue: _selectedPart,
            onSuggestionSelected: (value) {
              setState(() {
                _selectedPart = value;
                _partSearchCtrl.text = value;
              });
            },
          ),
          const SizedBox(height: 20),

          // Condition
          Text('Condition *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.text2)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [PartCondition.newPart, PartCondition.used, PartCondition.reconditioned, PartCondition.any]
                .map((c) => SelectableChip(label: c.label, selected: _condition == c, onTap: () => setState(() => _condition = c)))
                .toList(),
          ),
          const SizedBox(height: 16),

          // Urgency
          Text('Urgency *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.text2)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [Urgency.urgent, Urgency.normal, Urgency.sourcing]
                .map((u) => SelectableChip(label: u.label, selected: _urgency == u, onTap: () => setState(() => _urgency = u)))
                .toList(),
          ),
          const SizedBox(height: 16),

          // Zone
          Text('Send request to vendors in *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.text2)),
          const SizedBox(height: 10),
          _DropdownField(
            label: '',
            value: _zone,
            items: ['Nationwide', ...context.read<AppState>().country.cities],
            onChanged: (value) => setState(() => _zone = value ?? 'Nationwide'),
          ),

          const SizedBox(height: 32),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _previousStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Back',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Post Request',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SEARCHABLE DROPDOWN WIDGET
// ============================================================
class _SearchableDropdown extends StatefulWidget {
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?>? onChanged;
  final bool enabled;

  const _SearchableDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<_SearchableDropdown> createState() => _SearchableDropdownState();
}

class _SearchableDropdownState extends State<_SearchableDropdown> {
  late TextEditingController _searchCtrl;
  late FocusNode _focusNode;
  bool _showOptions = false;
  late List<String> _filteredItems;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _focusNode = FocusNode();
    _filteredItems = widget.items;
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(_SearchableDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    _filteredItems = widget.items;
  }

  void _onFocusChange() {
    setState(() => _showOptions = _focusNode.hasFocus);
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items;
      } else {
        _filteredItems = widget.items
            .where((item) => item.toLowerCase().startsWith(query.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayValue = widget.value ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text2)),
        const SizedBox(height: 8),
        TextField(
          controller: _searchCtrl,
          focusNode: _focusNode,
          enabled: widget.enabled,
          onChanged: _filterItems,
          decoration: InputDecoration(
            hintText: displayValue.isEmpty ? 'Type to search...' : displayValue,
            hintStyle: TextStyle(color: AppColors.text3),
            filled: true,
            fillColor: widget.enabled ? AppColors.surface : AppColors.text.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.accent, width: 2),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            suffixIcon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.text3),
          ),
          style: TextStyle(fontSize: 14, color: AppColors.text),
        ),
        if (_showOptions && widget.enabled && _filteredItems.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _filteredItems.length,
              itemBuilder: (context, index) {
                final item = _filteredItems[index];
                final isSelected = widget.value == item;
                return Material(
                  color: isSelected ? AppColors.accentTint : Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      widget.onChanged?.call(item);
                      _searchCtrl.clear();
                      _focusNode.unfocus();
                      setState(() => _showOptions = false);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item,
                            style: TextStyle(
                              fontSize: 14,
                              color: isSelected ? AppColors.accent : AppColors.text,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check_rounded, color: AppColors.accent, size: 18),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

// ============================================================
// DROPDOWN FIELD WIDGET (Regular, non-searchable)
// ============================================================
class _DropdownField extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?>? onChanged;
  final bool enabled;

  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty)
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text2)),
        if (label.isNotEmpty) const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: enabled ? AppColors.surface : AppColors.text.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButton<String>(
            value: value,
            items: items.map((item) {
              return DropdownMenuItem(value: item, child: Text(item));
            }).toList(),
            onChanged: enabled ? onChanged : null,
            isExpanded: true,
            underline: const SizedBox(),
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.text2),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            style: TextStyle(fontSize: 14, color: AppColors.text),
            dropdownColor: AppColors.surface,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SEARCH FIELD WITH AUTOCOMPLETE
// ============================================================
class _SearchField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String hintText;
  final List<String> suggestions;
  final String? selectedValue;
  final ValueChanged<String> onSuggestionSelected;

  const _SearchField({
    required this.label,
    required this.controller,
    required this.hintText,
    required this.suggestions,
    required this.selectedValue,
    required this.onSuggestionSelected,
  });

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  bool _showSuggestions = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _showSuggestions = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text2)),
        const SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: TextStyle(color: AppColors.text3),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.accent, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            suffixIcon: widget.suggestions.isNotEmpty && _showSuggestions
                ? Icon(Icons.search_rounded, color: AppColors.text3)
                : null,
          ),
          style: TextStyle(fontSize: 14, color: AppColors.text),
        ),
        if (_showSuggestions && widget.suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.suggestions.length,
              itemBuilder: (context, index) {
                final suggestion = widget.suggestions[index];
                final isSelected = widget.selectedValue == suggestion;
                return Material(
                  color: isSelected ? AppColors.accentTint : Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      widget.onSuggestionSelected(suggestion);
                      _focusNode.unfocus();
                      setState(() => _showSuggestions = false);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            suggestion,
                            style: TextStyle(
                              fontSize: 14,
                              color: isSelected ? AppColors.accent : AppColors.text,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check_rounded, color: AppColors.accent, size: 18),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
