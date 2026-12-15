import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/bag_entry.dart';
import '../models/order_record.dart';
import '../models/user_profile.dart';
import '../configs/routes.dart';
import '../controllers/app_controller.dart';
import '../controllers/main_user_controller.dart';
import '../configs/app_theme.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/gear_image.dart';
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
  final _controller = MainUserController();
  int _selectedTab = 0;

  Future<void> _checkout(BuildContext context, AppController state) async {
    final messenger = ScaffoldMessenger.of(context);
    final order = await _controller.checkout(state);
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

    final orders = state.orders;
    final firstName = user.firstName;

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
                      child: _WelcomeCard(
                        user: user,
                        onProfileTap: () => setState(() => _selectedTab = 3),
                      ),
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
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                      child: _SectionTitle(
                        title: 'QUICK ACCESS',
                        subtitle: 'Pick up where you left off',
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: _QuickAccessCard(
                              icon: Icons.directions_run_rounded,
                              title: 'Explore gear',
                              subtitle: 'Find your next essential',
                              onTap: () => setState(() => _selectedTab = 1),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _QuickAccessCard(
                              icon: Icons.shopping_bag_rounded,
                              title: 'Your bag',
                              subtitle:
                                  '${state.totalBagItems} ${state.totalBagItems == 1 ? 'item' : 'items'} ready',
                              onTap: () => setState(() => _selectedTab = 2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (orders.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                        child: Row(
                          children: [
                            const Expanded(
                              child: _SectionTitle(
                                title: 'RECENT ORDERS',
                                subtitle: 'Your latest store activity',
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => setState(() => _selectedTab = 2),
                              child: const Text('View all'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                        child: _OrderTile(order: orders.first),
                      ),
                    ),
                  ] else ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
                        child: AppCard(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.receipt_long_outlined,
                                color: AppColors.orange,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Your running kit starts here',
                                      style: AppText.title,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Browse the store to find gear for your $firstName runs.',
                                      style: AppText.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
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
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.directions_run_outlined),
            selectedIcon: Icon(Icons.directions_run_rounded),
            label: 'Gear',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.totalBagItems > 0,
              label: Text('${state.totalBagItems}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: state.totalBagItems > 0,
              label: Text('${state.totalBagItems}'),
              child: const Icon(Icons.shopping_bag_rounded),
            ),
            label: 'Bag',
          ),
          const NavigationDestination(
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

  final AppController state;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final total = state.totalBagKes;
    final entries = state.bagEntries;
    final orders = state.orders;

    return Backdrop(
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your bag', style: AppText.h1),
                    const SizedBox(height: 5),
                    Text(
                      '${state.totalBagItems} ${state.totalBagItems == 1 ? 'item' : 'items'} · ${fmtKes(total)}',
                      style: AppText.caption,
                    ),
                  ],
                ),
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
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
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
                            ? 'Placing order…'
                            : 'Continue to checkout · ${fmtKes(total)}',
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
  final AppController state;

  void _signOut(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You can sign back in to access your running hub.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pushNamedAndRemoveUntil(
                Routes.onboarding,
                (route) => false,
              );
              state.signOut();
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Backdrop(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            const Text('Your profile', style: AppText.h1),
            const SizedBox(height: 5),
            const Text(
              'Your running details and account settings.',
              style: AppText.caption,
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.orange.withValues(alpha: 0.12),
                    child: Text(
                      user.firstName.characters.first.toUpperCase(),
                      style: AppText.h2.copyWith(color: AppColors.orange),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: AppText.title),
                        const SizedBox(height: 4),
                        Text(user.email, style: AppText.caption),
                        const SizedBox(height: 10),
                        _Pill(
                          icon: Icons.directions_run_rounded,
                          label: switch (user.focus) {
                            'race' => 'Road & Race',
                            'trail' => 'Trail & Ultra',
                            _ => 'Daily Training',
                          },
                          color: AppColors.orange,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _WeeklyMileageCard(user: user, state: state),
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

// --------------------------------------------------------------- dashboard

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.user, required this.onProfileTap});

  final UserProfile user;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 206,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/backgrounds/nairobi_running_club.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0, 0.62),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x33000000),
                    Color(0xA6000000),
                    Color(0xE6000000),
                  ],
                  stops: [0, 0.48, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.directions_run_rounded,
                        color: AppColors.white,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'RUNNERS HUB',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const Spacer(),
                      Material(
                        color: AppColors.white.withValues(alpha: 0.18),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onProfileTap,
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: CircleAvatar(
                              radius: 19,
                              backgroundColor: AppColors.white,
                              child: Text(
                                user.firstName.characters.first.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    fmtDate(DateTime.now()).toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFD8DDE2),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Welcome back, ${user.firstName}!',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 28,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.label),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: AppText.caption),
        ],
      ],
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.orange, size: 21),
          ),
          const SizedBox(height: 15),
          Text(title, style: AppText.title),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption,
          ),
        ],
      ),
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

class _WeeklyMileageCard extends StatelessWidget {
  const _WeeklyMileageCard({required this.user, required this.state});

  final UserProfile user;
  final AppController state;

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
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.route_rounded,
                  size: 19,
                  color: AppColors.orange,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                  child: Text('Weekly mileage', style: AppText.title)),
              _Pill(
                icon: Icons.track_changes_rounded,
                label: focusLabel,
                color: AppColors.orange,
              ),
            ],
          ),
          const SizedBox(height: 16),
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
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              user.weeklyKm.toStringAsFixed(1),
                              style: AppText.h1.copyWith(fontSize: 32),
                            ),
                            const SizedBox(width: 7),
                            const Text('km / week', style: AppText.caption),
                          ],
                        ),
                        const SizedBox(height: 5),
                        const Row(
                          children: [
                            Icon(Icons.edit_outlined,
                                size: 14, color: AppColors.textMuted),
                            SizedBox(width: 4),
                            Text('Tap to edit your weekly target',
                                style: AppText.caption),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceAlt,
                  foregroundColor: AppColors.textMuted,
                ),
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
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.orange.withValues(alpha: 0.1),
                  foregroundColor: AppColors.orange,
                ),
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
