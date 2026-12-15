import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_services.dart';
import '../models/bag_entry.dart';
import '../models/gear_item.dart';
import '../models/order_record.dart';
import '../models/user_profile.dart';

/// Shared application controller for user, catalog, mileage, bag, and orders.
/// Views read it through [AppScope] and rebuild when it notifies listeners.
class AppController extends ChangeNotifier with WidgetsBindingObserver {
  AppController({DateTime Function()? clock})
      : _gear = [],
        _clock = clock ?? DateTime.now,
        _currentDay = _dateKey((clock ?? DateTime.now)()) {
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayReset();
  }

  static const String _bagPrefix = 'runnershub.bag.';
  static const String _distancePrefix = 'runnershub.weeklyKm.';
  static const String _ordersPrefix = 'runnershub.orders.';

  final List<GearItem> _gear;
  final List<BagEntry> _bag = [];
  final List<OrderRecord> _orders = [];
  final DateTime Function() _clock;
  String _currentDay;
  String? _bagKey;
  String? _ordersKey;
  String? _bagPersistenceError;
  String? _bagSyncError;
  Future<void> _pendingBagSave = Future<void>.value();
  Future<void> _pendingDistanceUpdate = Future<void>.value();
  Timer? _dayResetTimer;
  int _nextBagId = 0;
  int _nextLocalOrderId = 1;
  bool _isDisposed = false;
  bool _remoteBagLoaded = false;
  bool _localBagDirty = false;
  UserProfile? _user;
  bool _isLoadingGear = false;
  bool _gearLoaded = false;
  String? _gearLoadError;
  bool? _databaseConnected;
  bool _isCheckingDatabase = false;
  String? _distanceSyncError;
  String? _distancePersistenceError;
  bool _isCheckingOut = false;
  String? _checkoutError;

  // ---------------------------------------------------------------- getters

  UserProfile? get user => _user;
  bool get isLoadingGear => _isLoadingGear;
  String? get gearLoadError => _gearLoadError;
  bool? get databaseConnected => _databaseConnected;
  bool get isCheckingDatabase => _isCheckingDatabase;
  String? get bagPersistenceError => _bagPersistenceError;
  String? get bagSyncError => _bagSyncError;
  String? get distanceSyncError => _distanceSyncError;
  String? get distancePersistenceError => _distancePersistenceError;
  bool get isCheckingOut => _isCheckingOut;
  String? get checkoutError => _checkoutError;

  List<GearItem> get gear => List<GearItem>.unmodifiable(_gear);

  /// Active shopping bag, newest first.
  List<BagEntry> get bagEntries {
    _ensureCurrentDay();
    final copy = List<BagEntry>.of(_bag);
    copy.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return copy;
  }

  List<OrderRecord> get orders {
    final copy = List<OrderRecord>.of(_orders);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  int get totalBagItems {
    _ensureCurrentDay();
    return _bag.fold<int>(0, (sum, e) => sum + e.quantity);
  }

  int get totalBagKes {
    _ensureCurrentDay();
    return _bag.fold<int>(0, (sum, e) => sum + e.subtotalKes);
  }

  // ------------------------------------------------------------------- auth

  /// Sets the authenticated runner profile.
  Future<void> signIn(UserProfile profile) async {
    _user = profile;
    _bag.clear();
    _orders.clear();
    _nextBagId = 0;
    _bagPersistenceError = null;
    _bagSyncError = null;
    _distanceSyncError = null;
    _distancePersistenceError = null;
    _checkoutError = null;
    _remoteBagLoaded = profile.authToken == null;
    _localBagDirty = false;
    final encodedEmail = Uri.encodeComponent(profile.email.toLowerCase());
    _bagKey = '$_bagPrefix$encodedEmail';
    _ordersKey = '$_ordersPrefix$encodedEmail';
    await _restorePendingDistance();
    await _loadBag();
    await _loadOrders();
    await syncBag();
    await syncOrders();
    if (_isDisposed) return;
    notifyListeners();
  }

  void signOut() {
    _user = null;
    _databaseConnected = null;
    _bag.clear();
    _orders.clear();
    _bagKey = null;
    _ordersKey = null;
    _remoteBagLoaded = false;
    _localBagDirty = false;
    _distanceSyncError = null;
    _distancePersistenceError = null;
    _checkoutError = null;
    notifyListeners();
  }

  Future<void> checkDatabaseConnection() async {
    if (_isCheckingDatabase) return;
    _isCheckingDatabase = true;
    _databaseConnected = null;
    notifyListeners();
    try {
      _databaseConnected = await ApiService.checkDatabase();
    } catch (_) {
      _databaseConnected = false;
    } finally {
      _isCheckingDatabase = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<void> updateWeeklyKm(double newWeeklyKm) async {
    final current = _user;
    if (current == null) return;
    if (!newWeeklyKm.isFinite || newWeeklyKm < 5 || newWeeklyKm > 250) {
      throw RangeError.range(newWeeklyKm, 5, 250, 'newWeeklyKm');
    }

    final weeklyKm = (newWeeklyKm * 10).round() / 10;
    final updated = current.copyWith(weeklyKm: weeklyKm);
    _user = updated;
    _distanceSyncError = null;
    _distancePersistenceError = null;
    notifyListeners();

    await _saveDistanceCache(updated, syncPending: updated.authToken != null);

    final operation = _pendingDistanceUpdate.then((_) async {
      final token = updated.authToken;
      if (token == null) return;

      try {
        final saved = await ApiService.updateWeeklyDistance(
          userToken: token,
          weeklyKm: updated.weeklyKm,
        );
        if (_isCurrentDistanceUpdate(updated)) {
          _user = saved;
          _distanceSyncError = null;
          await _saveDistanceCache(saved, syncPending: false);
        }
      } catch (error) {
        if (_isCurrentDistanceUpdate(updated)) {
          _distanceSyncError = error.toString();
        }
      }
      if (!_isDisposed) notifyListeners();
    });
    _pendingDistanceUpdate = operation;
    await operation;
  }

  bool _isCurrentDistanceUpdate(UserProfile expected) {
    final current = _user;
    return current != null &&
        current.email == expected.email &&
        current.authToken == expected.authToken &&
        current.weeklyKm == expected.weeklyKm;
  }

  String _distanceCacheKey(String email) =>
      '$_distancePrefix${Uri.encodeComponent(email.toLowerCase())}';

  Future<void> _saveDistanceCache(
    UserProfile profile, {
    required bool syncPending,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _distanceCacheKey(profile.email),
        jsonEncode({
          'weekly_km': profile.weeklyKm,
          'sync_pending': syncPending,
        }),
      );
      _distancePersistenceError = null;
    } catch (error) {
      _distancePersistenceError = error.toString();
    }
    if (!_isDisposed) notifyListeners();
  }

  Future<void> _restorePendingDistance() async {
    final profile = _user;
    if (profile == null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(_distanceCacheKey(profile.email));
      if (stored == null) return;
      final decoded = jsonDecode(stored);
      if (decoded is Map<String, dynamic> &&
          const [
            'target_budget',
            'target_footwear',
            'target_apparel',
            'target_accessories',
          ].any(decoded.containsKey)) {
        final sanitized = Map<String, dynamic>.from(decoded)
          ..remove('target_budget')
          ..remove('target_footwear')
          ..remove('target_apparel')
          ..remove('target_accessories');
        await preferences.setString(
          _distanceCacheKey(profile.email),
          jsonEncode(sanitized),
        );
      }
      if (decoded is! Map<String, dynamic> ||
          decoded['sync_pending'] != true ||
          decoded['weekly_km'] is! num) {
        return;
      }
      final weeklyKm = (decoded['weekly_km'] as num).toDouble();
      if (!weeklyKm.isFinite || weeklyKm < 5 || weeklyKm > 250) return;
      if (_user?.email != profile.email) return;
      _user = profile.copyWith(
        weeklyKm: weeklyKm,
      );
      _distanceSyncError = 'A previous mileage update could not be synced.';
    } catch (error) {
      _distancePersistenceError = error.toString();
    }
  }

  // ---------------------------------------------------------------- catalog

  /// Adds a gear item to the in-memory store list; newest items appear first.
  void addGear(GearItem item) {
    _gear.insert(0, item);
    notifyListeners();
  }

  Future<void> loadGear({bool retry = false}) async {
    if (_isLoadingGear || (_gearLoaded && !retry)) return;

    _isLoadingGear = true;
    _gearLoadError = null;
    notifyListeners();

    try {
      final rows = await ApiService.getGear();
      final loadedGear = rows.map(GearItem.fromJson).toList();
      _gear
        ..clear()
        ..addAll(loadedGear);
      _gearLoaded = true;
    } catch (error) {
      _gearLoadError = error.toString();
    } finally {
      _isLoadingGear = false;
      notifyListeners();
    }
  }

  // -------------------------------------------------------------------- bag

  Future<void> addBagEntry(
    GearItem gear,
    int quantity, {
    String? selectedSize,
    DateTime? at,
  }) async {
    await _prepareBagMutation();
    final size =
        selectedSize ?? GearCategories.sizeOptionsFor(gear.category).first;
    final existingIndex = _bag.indexWhere(
      (e) => e.gear.id == gear.id && e.selectedSize == size,
    );
    if (existingIndex != -1) {
      final existing = _bag[existingIndex];
      final combined = (existing.quantity + quantity).clamp(1, 20);
      _bag[existingIndex] = existing.copyWith(quantity: combined);
    } else {
      _bag.add(BagEntry(
        id: 'bag_${_nextBagId++}',
        gear: gear,
        quantity: quantity.clamp(1, 20),
        selectedSize: size,
        addedAt: at ?? _clock(),
      ));
    }
    _localBagDirty = true;
    notifyListeners();
    await _saveBag();
  }

  Future<void> updateBagEntry(
    String id,
    int quantity, {
    String? selectedSize,
  }) async {
    await _prepareBagMutation();
    final index = _bag.indexWhere((e) => e.id == id);
    if (index == -1) return;
    _bag[index] = _bag[index].copyWith(
      quantity: quantity.clamp(1, 20),
      selectedSize: selectedSize,
    );
    _localBagDirty = true;
    notifyListeners();
    await _saveBag();
  }

  Future<void> removeBagEntry(String id) async {
    await _prepareBagMutation();
    final oldLength = _bag.length;
    _bag.removeWhere((e) => e.id == id);
    if (_bag.length == oldLength) return;
    _localBagDirty = true;
    notifyListeners();
    await _saveBag();
  }

  /// Puts a previously removed bag item back (used by the "UNDO" snackbar).
  Future<void> restoreBagEntry(BagEntry entry) async {
    await _prepareBagMutation();
    if (_bag.any((e) => e.id == entry.id)) return;
    if (_dateKey(entry.addedAt) != _currentDay) return;
    _bag.add(entry);
    _localBagDirty = true;
    notifyListeners();
    await _saveBag();
  }

  Future<OrderRecord?> checkoutBag() async {
    if (_isCheckingOut || _bag.isEmpty) return null;
    final user = _user;
    if (user == null) return null;

    _isCheckingOut = true;
    _checkoutError = null;
    notifyListeners();

    try {
      await _prepareBagMutation();
      final OrderRecord order;
      final token = user.authToken;
      if (token != null) {
        await _uploadBag();
        final response = await ApiService.checkoutBag(
          userToken: token,
          date: _currentDay,
        );
        order = OrderRecord.fromJson(
          Map<String, dynamic>.from(response['order'] as Map),
        );
        _gearLoaded = false; // refresh stock counts on next browse
      } else {
        final now = _clock();
        order = OrderRecord(
          id: 'local_${_nextLocalOrderId++}',
          orderNumber:
              'RH-${now.millisecondsSinceEpoch.toString().substring(7)}',
          itemCount: totalBagItems,
          totalKes: totalBagKes,
          status: 'Confirmed',
          createdAt: now,
        );
      }

      _orders.insert(0, order);
      _bag.clear();
      _localBagDirty = false;
      await _saveLocalBag();
      await _saveLocalOrders();
      return order;
    } catch (error) {
      _checkoutError = error.toString();
      return null;
    } finally {
      _isCheckingOut = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<void> _loadBag() async {
    _ensureCurrentDay();
    final key = _bagKey;
    if (key == null) return;
    try {
      await _pendingBagSave;
      final preferences = await SharedPreferences.getInstance();
      if (_isDisposed || _bagKey != key || _user == null) return;
      if (_ensureCurrentDay()) return;
      final stored = preferences.getString(key);
      if (stored == null) return;

      final saved = jsonDecode(stored);
      if (saved is! Map<String, dynamic> ||
          saved['date'] != _currentDay ||
          saved['entries'] is! List) {
        await preferences.remove(key);
        return;
      }

      final entries = (saved['entries'] as List)
          .map((entry) =>
              BagEntry.fromJson(Map<String, dynamic>.from(entry as Map)))
          .where((entry) => _dateKey(entry.addedAt) == _currentDay)
          .toList();
      if (_isDisposed) return;
      _bag
        ..clear()
        ..addAll(entries);
      for (final entry in entries) {
        final id = int.tryParse(entry.id.replaceFirst('bag_', ''));
        if (id != null && id >= _nextBagId) _nextBagId = id + 1;
      }
      _bagPersistenceError = null;
    } catch (error) {
      _bagPersistenceError = error.toString();
    }
  }

  Future<void> _loadOrders() async {
    final key = _ordersKey;
    if (key == null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      if (_isDisposed || _ordersKey != key || _user == null) return;
      final stored = preferences.getString(key);
      if (stored == null) return;
      final decoded = jsonDecode(stored);
      if (decoded is! List) return;
      final parsed = decoded
          .map((o) => OrderRecord.fromJson(Map<String, dynamic>.from(o as Map)))
          .toList();
      _orders
        ..clear()
        ..addAll(parsed);
    } catch (_) {
      // Ignore corrupt local orders cache; remote sync will refresh it.
    }
  }

  Future<void> _saveLocalOrders() async {
    final key = _ordersKey;
    if (key == null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        key,
        jsonEncode(_orders.map((o) => o.toJson()).toList()),
      );
    } catch (_) {
      // Best-effort local cache for order history.
    }
  }

  Future<void> _prepareBagMutation() async {
    _ensureCurrentDay();
    if (_user?.authToken != null && !_remoteBagLoaded) {
      await syncBag();
    }
  }

  Future<void> _saveBag() async {
    await _saveLocalBag();
    if (_remoteBagLoaded) await _uploadBag();
  }

  Future<void> _saveLocalBag() {
    final key = _bagKey;
    if (key == null) return Future<void>.value();

    final payload = jsonEncode({
      'date': _currentDay,
      'entries': _bag.map((entry) => entry.toJson()).toList(),
    });
    final save = _pendingBagSave.then((_) async {
      try {
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString(key, payload);
        if (_bagKey == key) _bagPersistenceError = null;
      } catch (error) {
        if (_bagKey == key) {
          _bagPersistenceError = error.toString();
        }
      }
      if (!_isDisposed) notifyListeners();
    });
    _pendingBagSave = save;
    return save;
  }

  bool _ensureCurrentDay() {
    final today = _dateKey(_clock());
    if (today == _currentDay) return false;

    _currentDay = today;
    _bag.clear();
    _nextBagId = 0;
    _remoteBagLoaded = _user?.authToken == null;
    _localBagDirty = false;
    unawaited(_saveLocalBag());
    return true;
  }

  Future<void> syncBag() async {
    final user = _user;
    final token = user?.authToken;
    if (token == null) {
      _remoteBagLoaded = true;
      return;
    }

    _ensureCurrentDay();
    final date = _currentDay;
    try {
      final response = await ApiService.getBag(
        userToken: token,
        date: date,
      );
      if (_isDisposed || _user?.authToken != token) return;
      if (_ensureCurrentDay()) return;

      final rows = response['entries'];
      if (rows is! List) {
        throw const FormatException(
            'The API returned an invalid shopping bag.');
      }

      if (response['exists'] == true) {
        if (_localBagDirty) {
          await ApiService.saveBag(
            userToken: token,
            date: date,
            entries: _bag.map((entry) => entry.toJson()).toList(),
          );
          _localBagDirty = false;
        } else {
          final entries = rows
              .map((entry) =>
                  BagEntry.fromJson(Map<String, dynamic>.from(entry as Map)))
              .where((entry) => _dateKey(entry.addedAt) == date)
              .toList();
          _bag
            ..clear()
            ..addAll(entries);
          _nextBagId = 0;
          for (final entry in entries) {
            final id = int.tryParse(entry.id.replaceFirst('bag_', ''));
            if (id != null && id >= _nextBagId) _nextBagId = id + 1;
          }
          await _saveLocalBag();
        }
      } else {
        await ApiService.saveBag(
          userToken: token,
          date: date,
          entries: _bag.map((entry) => entry.toJson()).toList(),
        );
        _localBagDirty = false;
      }
      if (_isDisposed || _user?.authToken != token) return;
      _remoteBagLoaded = true;
      _bagSyncError = null;
    } catch (error) {
      if (_user?.authToken == token) {
        _remoteBagLoaded = false;
        _bagSyncError = error.toString();
      }
    }
    if (!_isDisposed) notifyListeners();
  }

  Future<void> syncOrders() async {
    final token = _user?.authToken;
    if (token == null) return;
    try {
      final rows = await ApiService.getOrders(userToken: token);
      if (_isDisposed || _user?.authToken != token) return;
      _orders
        ..clear()
        ..addAll(rows.map(OrderRecord.fromJson));
      await _saveLocalOrders();
      if (!_isDisposed) notifyListeners();
    } catch (_) {
      // Order history sync is non-blocking; local cache remains visible.
    }
  }

  Future<void> _uploadBag() async {
    final token = _user?.authToken;
    if (token == null) return;
    try {
      await ApiService.saveBag(
        userToken: token,
        date: _currentDay,
        entries: _bag.map((entry) => entry.toJson()).toList(),
      );
      if (_user?.authToken == token) {
        _bagSyncError = null;
        _localBagDirty = false;
      }
    } catch (error) {
      if (_user?.authToken == token) {
        _bagSyncError = error.toString();
      }
    }
  }

  void _scheduleDayReset() {
    _dayResetTimer?.cancel();
    final now = _clock();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dayResetTimer = Timer(tomorrow.difference(now), () {
      if (_isDisposed) return;
      final dayChanged = _ensureCurrentDay();
      notifyListeners();
      if (dayChanged) unawaited(syncBag());
      _scheduleDayReset();
    });
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final dayChanged = _ensureCurrentDay();
    if (dayChanged) {
      notifyListeners();
      unawaited(syncBag());
    }
    _scheduleDayReset();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _dayResetTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// Makes [AppController] available to the widget tree.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController super.notifier,
    required super.child,
  });

  /// Use inside `build` – the widget rebuilds when the state changes.
  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found above this context');
    return scope!.notifier!;
  }

  /// Use inside callbacks – reads the state without subscribing to changes.
  static AppController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found above this context');
    return scope!.notifier!;
  }
}
