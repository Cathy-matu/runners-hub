import 'dart:async';

import 'package:flutter/material.dart';

import '../models/gear_item.dart';
import '../configs/routes.dart';
import '../state/app_state.dart';
import '../configs/app_theme.dart';
import '../utils/format.dart';
import '../widgets/backdrop.dart';
import '../widgets/gear_card.dart';
import '../widgets/quantity_sheet.dart';

/// Searchable, filterable running gear catalog. Tapping an item opens the
/// size + quantity sheet; confirming adds it to the bag.
class GearSelectionPage extends StatefulWidget {
  const GearSelectionPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<GearSelectionPage> createState() => _GearSelectionPageState();
}

class _GearSelectionPageState extends State<GearSelectionPage> {
  final _search = TextEditingController();
  String _query = '';
  String _category = GearCategories.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(AppScope.read(context).loadGear());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<GearItem> _filtered(List<GearItem> items) {
    final q = _query.trim().toLowerCase();
    return items.where((item) {
      final inCategory =
          _category == GearCategories.all || item.category == _category;
      final matches = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.sizeSpec.toLowerCase().contains(q);
      return inCategory && matches;
    }).toList();
  }

  Future<void> _pick(GearItem gear) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final selection = await showQuantitySheet(context, gear: gear);
    if (selection == null || !mounted) return;

    await state.addBagEntry(
      gear,
      selection.quantity,
      selectedSize: selection.selectedSize,
    );
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Added ${selection.quantity}× ${gear.name} (${selection.selectedSize}) · '
            '${fmtKes(gear.priceKes * selection.quantity)}',
          ),
        ),
      );
    if (!widget.embedded) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items = _filtered(state.gear);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: widget.embedded
            ? null
            : IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Routes.back(context),
              ),
        title: Text(
          widget.embedded ? 'Running Gear' : 'Runners Hub Store',
          style: AppText.h2,
        ),
      ),
      body: Backdrop(
        child: Column(
          children: [
            // ---- Search ----
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                cursorColor: AppColors.neon,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search shoes, shades, shorts, vests…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),

            // ---- Category chips ----
            SizedBox(
              height: 60,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                itemCount: GearCategories.filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = GearCategories.filters[index];
                  final selected = category == _category;
                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = category),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.neon,
                    side: BorderSide(
                      color: selected ? AppColors.neon : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color:
                          selected ? AppColors.onAccent : AppColors.textPrimary,
                    ),
                  );
                },
              ),
            ),

            if (state.isLoadingGear)
              const LinearProgressIndicator(minHeight: 2),
            if (state.gearLoadError case final error?)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Could not load store catalog: $error',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.orange),
                      ),
                    ),
                    TextButton(
                      onPressed: state.isLoadingGear
                          ? null
                          : () => unawaited(state.loadGear(retry: true)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),

            // ---- Results ----
            Expanded(
              child: items.isEmpty
                  ? const _NoResults()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return GearCard(gear: item, onTap: () => _pick(item));
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 44, color: AppColors.textMuted),
            SizedBox(height: 12),
            Text('No gear found', style: AppText.title),
            SizedBox(height: 4),
            Text('Try another search or category.', style: AppText.caption),
          ],
        ),
      ),
    );
  }
}
