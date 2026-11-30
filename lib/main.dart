import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rak_customer/app/app.dart';
import 'package:rak_customer/core/theme/app_theme.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/features/notifications/domain/usecases/register_device.dart';
import 'package:rak_customer/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.statusBar);
  await configureDependencies();
  final sessionCubit = sl<SessionCubit>();
  await sessionCubit.restore();
  FirebaseMessaging.instance.onTokenRefresh.listen((_) {
    final state = sessionCubit.state;
    if (state is SessionAuthenticated) {
      unawaited(sl<RegisterDevice>()(state.account.id));
    }
  });
  runApp(RakCustomerApp(sessionCubit: sessionCubit));
}
