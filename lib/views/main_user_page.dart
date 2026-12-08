import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/bag_entry.dart';
import '../models/order_record.dart';
import '../models/user_profile.dart';
import '../configs/routes.dart';
import '../state/app_state.dart';
import '../configs/app_theme.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/gear_image.dart';
import '../widgets/gradient_button.dart';
import '../widgets/quantity_sheet.dart';
import '../widgets/spec_pill.dart';
import 'gear_selection_page.dart';

/// Store dashboard: runner details, weekly mileage, gear, bag, and recent orders.
class MainUserPage extends StatefulWidget {
  const MainUserPage({super.key});

  @override
  State<MainUserPage> createState() => _MainUserPageState();
}

class _MainUserPageState extends State<MainUserPage> {
  int _selectedTab = 0;

  Future<void> _checkout(BuildContext context, AppState state) async {
    final messenger = ScaffoldMessenger.of(context);
    final order = await state.checkoutBag();
    if (!context.mounted) return;
    if (order == null) {
      final err = state.checkoutError;
      if (err != null) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Checkout failed: $err')));
      }
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Order ${order.orderNumber} confirmed · ${fmtKes(order.totalKes)}',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    if (user == null) return const Scaffold(body: SizedBox.shrink());

    final entries = state.bagEntries;
    final orders = state.orders;

    return Scaffold(
      body: IndexedStack(
        index: _selectedTab,
        children: [
          Backdrop(
            child: SafeArea(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: _Header(user: user, state: state),
                    ),
                  ),
                  if (state.bagPersistenceError case final error?)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Text(
                          'Could not save your bag on this device: $error',
                          style: const TextStyle(color: AppColors.orange),
                        ),
                      ),
                    ),
                  if (state.bagSyncError case final error?)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Could not sync your bag: $error',
                                style: const TextStyle(color: AppColors.orange),
                              ),
                            ),
                            TextButton(
                              onPressed: () async => state.syncBag(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: _WeeklyMileageCard(user: user, state: state),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: _ConnectionStatus(user: user, state: state),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: GradientButton(
                        label: 'Browse Running Gear',
                        icon: Icons.storefront_rounded,
                        onPressed: () =>
                            Navigator.of(context).pushNamed(Routes.catalog),
                      ),
                    ),
                  ),
                  if (entries.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: state.isCheckingOut
                                ? null
                                : () => _checkout(context, state),
                            icon: state.isCheckingOut
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(
                                    Icons.shopping_cart_checkout_rounded),
                            label: Text(
                              state.isCheckingOut
                                  ? 'Placing Order...'
                                  : 'Checkout Bag · ${fmtKes(state.totalBagKes)}',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.neon,
                              side: const BorderSide(color: AppColors.neon),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.card),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                      child: Row(
                        children: [
                          const Text('YOUR BAG', style: AppText.label),
                          const Spacer(),
                          Text(
                            '${state.totalBagItems} ${state.totalBagItems == 1 ? 'item' : 'items'}',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (entries.isEmpty)
                    const SliverToBoxAdapter(child: _EmptyBag())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      sliver: SliverList.separated(
                        itemCount: entries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) =>
                            _BagTile(entry: entries[index]),
                      ),
                    ),
                  if (orders.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        child: Row(
                          children: [
                            const Text('RECENT ORDERS', style: AppText.label),
                            const Spacer(),
                            Text(
                              '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                      sliver: SliverList.separated(
                        itemCount: orders.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) =>
                            _OrderTile(order: orders[index]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const GearSelectionPage(embedded: true),
          _BagPage(
            state: state,
            onCheckout: () => _checkout(context, state),
          ),
          _RunnerProfilePage(user: user, state: state),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_run_outlined),
            selectedIcon: Icon(Icons.directions_run_rounded),
            label: 'Gear',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag_rounded),
            label: 'Bag',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _BagPage extends StatelessWidget {
  const _BagPage({required this.state, required this.onCheckout});

  final AppState state;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final entries = state.bagEntries;
    final orders = state.orders;

    return Backdrop(
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text('Your Bag', style: AppText.h1),
              ),
            ),
            if (state.bagPersistenceError case final error?)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    'Could not save your bag on this device: $error',
                    style: const TextStyle(color: AppColors.orange),
                  ),
                ),
              ),
            if (state.bagSyncError case final error?)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    'Could not sync your bag: $error',
                    style: const TextStyle(color: AppColors.orange),
                  ),
                ),
              ),
            if (entries.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: SizedBox(
                    height: 52,
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: state.isCheckingOut ? null : onCheckout,
                      icon: state.isCheckingOut
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.shopping_cart_checkout_rounded),
                      label: Text(
                        state.isCheckingOut
                            ? 'Placing Order...'
                            : 'Checkout Bag · ${fmtKes(state.totalBagKes)}',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.neon,
                        side: const BorderSide(color: AppColors.neon),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  children: [
                    const Text('YOUR ITEMS', style: AppText.label),
                    const Spacer(),
                    Text(
                      '${state.totalBagItems} ${state.totalBagItems == 1 ? 'item' : 'items'}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ),
            if (entries.isEmpty)
              const SliverToBoxAdapter(child: _EmptyBag())
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _BagTile(entry: entries[index]),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    const Text('RECENT ORDERS', style: AppText.label),
                    const Spacer(),
                    Text(
                      '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ),
            if (orders.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Text('Your completed orders will appear here.',
                      style: AppText.caption),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverList.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _OrderTile(order: orders[index]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RunnerProfilePage extends StatelessWidget {
  const _RunnerProfilePage({required this.user, required this.state});

  final UserProfile user;
  final AppState state;

  void _signOut(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      Routes.onboarding,
      (route) => false,
    );
    state.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Backdrop(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            const Text('Runner Profile', style: AppText.h1),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.neon.withValues(alpha: 0.18),
                    child: Text(
                      user.firstName.characters.first.toUpperCase(),
                      style: AppText.h2.copyWith(color: AppColors.neon),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: AppText.title),
                        const SizedBox(height: 4),
                        Text(user.email, style: AppText.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _WeeklyMileageCard(user: user, state: state),
            const SizedBox(height: 16),
            _ConnectionStatus(user: user, state: state),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => _signOut(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- header

class _Header extends StatelessWidget {
  const _Header({required this.user, required this.state});

  final UserProfile user;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fmtDate(DateTime.now()), style: AppText.caption),
                  const SizedBox(height: 4),
                  Text('Welcome back, ${user.firstName}!', style: AppText.h1),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Menu',
              color: AppColors.surfaceAlt,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (_) {
                final nav = Navigator.of(context);
                nav.pushNamedAndRemoveUntil(
                  Routes.onboarding,
                  (r) => false,
                );
                state.signOut();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'signout',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.logout_rounded),
                    title: Text('Sign out'),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Pill(
          icon: Icons.straighten_rounded,
          label: 'EU ${user.shoeSizeEu.toStringAsFixed(0)}',
          color: AppColors.sky,
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionStatus extends StatefulWidget {
  const _ConnectionStatus({required this.user, required this.state});

  final UserProfile user;
  final AppState state;

  @override
  State<_ConnectionStatus> createState() => _ConnectionStatusState();
}

class _ConnectionStatusState extends State<_ConnectionStatus> {
  @override
  void initState() {
    super.initState();
    if (widget.user.authToken != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(widget.state.checkDatabaseConnection());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authenticated = widget.user.authToken != null;
    final databaseConnected = widget.state.databaseConnected;
    final databaseLabel = databaseConnected == true
        ? 'DATABASE CONNECTED'
        : widget.state.isCheckingDatabase
            ? 'CHECKING DATABASE'
            : authenticated
                ? 'DATABASE UNAVAILABLE'
                : 'DATABASE NOT CHECKED';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Pill(
          icon: authenticated
              ? Icons.verified_user_rounded
              : Icons.person_outline_rounded,
          label: authenticated ? 'AUTHENTICATED' : 'LOCAL SESSION',
          color: authenticated ? AppColors.success : AppColors.textMuted,
        ),
        _Pill(
          icon: databaseConnected == true
              ? Icons.storage_rounded
              : Icons.cloud_off_rounded,
          label: databaseLabel,
          color: databaseConnected == true
              ? AppColors.success
              : AppColors.textMuted,
        ),
      ],
    );
  }
}

class _WeeklyMileageCard extends StatelessWidget {
  const _WeeklyMileageCard({required this.user, required this.state});

  final UserProfile user;
  final AppState state;

  Future<void> _editDistance(BuildContext context) async {
    final result = await showDialog<_DistanceEditResult>(
      context: context,
      builder: (context) => _DistanceEditDialog(initialKm: user.weeklyKm),
    );
    if (result == null) return;
    await state.updateWeeklyKm(result.weeklyKm);
  }

  @override
  Widget build(BuildContext context) {
    final focusLabel = switch (user.focus) {
      'race' => 'Road & Race',
      'trail' => 'Trail & Ultra',
      _ => 'Daily Training',
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('WEEKLY MILEAGE', style: AppText.label),
              ),
              _Pill(
                icon: Icons.track_changes_rounded,
                label: focusLabel,
                color: AppColors.neon,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _editDistance(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${user.weeklyKm.toStringAsFixed(1)} km / wk',
                          style: AppText.h1.copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: 2),
                        const Text('Tap to enter exact mileage',
                            style: AppText.caption),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Decrease weekly mileage by 5 km',
                onPressed: user.weeklyKm <= 5
                    ? null
                    : () => state.updateWeeklyKm(
                          (user.weeklyKm - 5).clamp(5, 250).toDouble(),
                        ),
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: AppColors.textMuted,
              ),
              IconButton(
                tooltip: 'Increase weekly mileage by 5 km',
                onPressed: user.weeklyKm >= 250
                    ? null
                    : () => state.updateWeeklyKm(
                          (user.weeklyKm + 5).clamp(5, 250).toDouble(),
                        ),
                icon: const Icon(Icons.add_circle_outline_rounded),
                color: AppColors.neon,
              ),
            ],
          ),
          if (state.distanceSyncError != null) ...[
            const SizedBox(height: 8),
            Text(
              'Mileage is saved on this device but could not sync: '
              '${state.distanceSyncError}',
              style: const TextStyle(color: AppColors.orange),
            ),
          ],
          if (state.distancePersistenceError != null) ...[
            const SizedBox(height: 6),
            Text(
              'Could not cache mileage on this device: '
              '${state.distancePersistenceError}',
              style: const TextStyle(color: AppColors.orange),
            ),
          ],
        ],
      ),
    );
  }
}

class _DistanceEditResult {
  const _DistanceEditResult(this.weeklyKm);

  final double weeklyKm;
}

class _DistanceEditDialog extends StatefulWidget {
  const _DistanceEditDialog({required this.initialKm});

  final double initialKm;

  @override
  State<_DistanceEditDialog> createState() => _DistanceEditDialogState();
}

class _DistanceEditDialogState extends State<_DistanceEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _distance;

  @override
  void initState() {
    super.initState();
    _distance = TextEditingController(
      text: widget.initialKm.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _distance.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _DistanceEditResult(double.parse(_distance.text.trim())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceAlt,
      title: const Text('Update weekly mileage'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              controller: _distance,
              label: 'Weekly distance (km)',
              icon: Icons.route_rounded,
              suffixText: 'km',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              validator: _validateDistance,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  String? _validateDistance(String? value) {
    final required = Validators.required(value, 'Weekly distance');
    if (required != null) return required;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || !parsed.isFinite) return 'Numbers only';
    if (parsed < 5 || parsed > 250) return 'Enter 5–250 km';
    return null;
  }
}

// ---------------------------------------------------------------- bag list

class _EmptyBag extends StatelessWidget {
  const _EmptyBag();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 40),
      child: AppCard(
        padding: EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Icon(Icons.shopping_bag_outlined,
                  size: 40, color: AppColors.textMuted),
              SizedBox(height: 12),
              Text('Your bag is empty', style: AppText.title),
              SizedBox(height: 4),
              Text(
                'Tap "Browse Running Gear" to add shoes, shades, vests & more.',
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BagTile extends StatelessWidget {
  const _BagTile({required this.entry});

  final BagEntry entry;

  Future<void> _edit(BuildContext context) async {
    final state = AppScope.read(context);
    final selection = await showQuantitySheet(
      context,
      gear: entry.gear,
      initialQuantity: entry.quantity,
      initialSize: entry.selectedSize,
      confirmLabel: 'Save changes',
    );
    if (selection != null) {
      await state.updateBagEntry(
        entry.id,
        selection.quantity,
        selectedSize: selection.selectedSize,
      );
    }
  }

  Future<void> _delete(BuildContext context) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    await state.removeBagEntry(entry.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${entry.gear.name}'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () async => state.restoreBagEntry(entry),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final gear = entry.gear;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GearImage(gear: gear, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gear.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.quantity} × ${fmtKes(gear.priceKes)} · '
                  '${fmtTime(entry.addedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: 8),
                SpecPillRow(
                  weightGrams: entry.totalWeightGrams,
                  stock: gear.stock,
                  rating: gear.rating,
                  sizeLabel: entry.selectedSize,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  fmtKes(entry.subtotalKes),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_rounded, size: 20),
                    color: AppColors.textMuted,
                    onPressed: () => _edit(context),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_rounded, size: 20),
                    color: AppColors.danger,
                    onPressed: () => _delete(context),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surfaceAlt,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.neon.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.neon,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.orderNumber, style: AppText.title),
                const SizedBox(height: 2),
                Text(
                  '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'} · '
                  '${order.status} · ${fmtTime(order.createdAt)}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          Text(
            fmtKes(order.totalKes),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.neon,
            ),
          ),
        ],
      ),
    );
  }
}
