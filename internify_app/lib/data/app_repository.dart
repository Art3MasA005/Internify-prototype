import 'package:flutter/foundation.dart';

import '../domain/entities/job.dart';
import '../domain/entities/user.dart';
import 'app_data.dart';
import 'local_storage.dart';
import 'seed_data.dart';

/// The single source of truth. Holds the data and the signed-in user, saves
/// changes, and tells the UI to rebuild (it is a [ChangeNotifier]).
///
/// Services change the lists and then call [commit].
class AppRepository extends ChangeNotifier {
  AppRepository(this._storage) {
    data = _storage.loadData() ?? buildSeedData();
    _sessionUserId = _storage.loadSession();
    _storage.saveData(data);
  }

  final LocalStorage _storage;
  late AppData data;
  String? _sessionUserId;

  // ---- lookups ----
  AppUser? userById(String? id) => data.users.where((u) => u.id == id).firstOrNull;
  Job? jobById(String? id) => data.jobs.where((j) => j.id == id).firstOrNull;
  AppUser? userByEmail(String email) {
    final e = email.trim().toLowerCase();
    return data.users.where((u) => u.email.toLowerCase() == e).firstOrNull;
  }

  // ---- session ----
  /// The signed-in user. A suspended account counts as signed out.
  AppUser? get currentUser {
    final u = userById(_sessionUserId);
    return (u != null && !u.suspended) ? u : null;
  }

  void startSession(String userId) {
    _sessionUserId = userId;
    _storage.saveSession(userId);
    notifyListeners();
  }

  void endSession() {
    _sessionUserId = null;
    _storage.saveSession(null);
    notifyListeners();
  }

  // ---- persistence ----
  /// Save and refresh the UI. Call after every change.
  void commit() {
    _storage.saveData(data);
    notifyListeners();
  }

  /// Restore the demo data and sign out.
  Future<void> reset() async {
    await _storage.clear();
    data = buildSeedData();
    _sessionUserId = null;
    await _storage.saveData(data);
    notifyListeners();
  }
}
