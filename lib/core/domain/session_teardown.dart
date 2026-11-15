import 'dart:async';

/// Implemented by anything that holds per-account state in memory (cubits,
/// caches, stream feeds) so it can be wiped on sign-out and account switch.
///
/// F-07: there must be exactly one owner of "session teardown" — this registry
/// — instead of ad-hoc clears scattered across cubits.
abstract class SessionScoped {
  /// Drops all account-scoped in-memory state. Must be safe to call when there
  /// is nothing to clear.
  FutureOr<void> clearSession();
}

/// Single place that every account-scoped holder registers with. On sign-out
/// and account switch the [SessionCubit] calls [clear] so no previous account's
/// favourites, asset grants, cart feeds or similar leak into the next account
/// in the same process.
class SessionTeardown {
  final List<SessionScoped> _registered = <SessionScoped>[];

  /// Registers a holder. Idempotent — registering the same instance twice is a
  /// no-op so lazy singletons can self-register on first creation.
  void register(SessionScoped scoped) {
    if (!_registered.contains(scoped)) {
      _registered.add(scoped);
    }
  }

  void unregister(SessionScoped scoped) => _registered.remove(scoped);

  /// Clears every registered holder. Errors from one holder do not stop the
  /// others, so a single faulty clear can't leave stale account data behind.
  Future<void> clear() async {
    for (final scoped in List<SessionScoped>.of(_registered)) {
      try {
        await scoped.clearSession();
      } catch (_) {}
    }
  }
}
