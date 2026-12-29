import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/domain/entities/account.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/features/auth/domain/usecases/get_current_session.dart';
import 'package:rak_customer/features/auth/domain/usecases/logout.dart';

sealed class SessionState {
  const SessionState();
}

class SessionUnknown extends SessionState {
  const SessionUnknown();
}

class SessionUnauthenticated extends SessionState {
  const SessionUnauthenticated();
}

class SessionAuthenticated extends SessionState {
  const SessionAuthenticated(this.account);
  final Account account;
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required GetCurrentSession getCurrentSession,
    required Logout logout,
    this.onSessionEstablished,
    this.onSessionCleared,
    SessionTeardown? teardown,
  }) : _getCurrentSession = getCurrentSession,
       _logout = logout,
       _teardown = teardown,
       super(const SessionUnknown());

  final GetCurrentSession _getCurrentSession;
  final Logout _logout;
  final SessionTeardown? _teardown;
  final Future<void> Function(String accountId)? onSessionEstablished;
  final Future<void> Function(String accountId)? onSessionCleared;
  bool _isRefreshingProfile = false;
  bool _profileRefreshed = false;

  Future<void> refreshProfile({bool forceRefresh = false}) async {
    if (state is! SessionAuthenticated) return;
    if (_isRefreshingProfile || (_profileRefreshed && !forceRefresh)) return;
    _isRefreshingProfile = true;
    try {
      final result = await _getCurrentSession();
      if (isClosed) return;
      result.fold(
        onSuccess: (session) {
          _profileRefreshed = true;
          if (session != null) {
            emit(SessionAuthenticated(session.account));
          }
        },
        onFailure: (_) {},
      );
    } finally {
      _isRefreshingProfile = false;
    }
  }

  Future<void> restore() async {
    final result = await _getCurrentSession();
    await result.fold(
      onSuccess: (session) async {
        if (session == null) {
          emit(const SessionUnauthenticated());
          return;
        }
        emit(SessionAuthenticated(session.account));
        unawaited(_safeEstablish(session.account.id));
      },
      onFailure: (_) async => emit(const SessionUnauthenticated()),
    );
  }

  void updateAccount(Account account) {
    if (state is SessionAuthenticated) {
      emit(SessionAuthenticated(account));
    }
  }

  void signedIn(Account account) {
    final previous = state;
    // F-07: account switch without a sign-out in between — wipe the prior
    // account's in-memory state before showing the new one.
    if (previous is SessionAuthenticated &&
        previous.account.id != account.id) {
      unawaited(_teardown?.clear());
    }
    emit(SessionAuthenticated(account));
    unawaited(_safeEstablish(account.id));
  }

  Future<void> signOut() async {
    final session = state;
    if (session is SessionAuthenticated) {
      await _safeClear(session.account.id);
    }
    await _logout();
    // F-07: drop all account-scoped in-memory state on sign-out.
    await _teardown?.clear();
    emit(const SessionUnauthenticated());
  }

  Future<void> _safeEstablish(String accountId) async {
    try {
      await onSessionEstablished?.call(accountId);
    } catch (_) {}
  }

  Future<void> _safeClear(String accountId) async {
    try {
      await onSessionCleared?.call(accountId);
    } catch (_) {}
  }
}
