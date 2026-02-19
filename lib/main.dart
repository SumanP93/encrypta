import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';

import 'bloc_observer.dart';
import 'injection_container.dart' as di;
import 'app/encrypta_app.dart'; // Import dart:io

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize dependency injection
  await di.init();

  // Set BLoC observer for logging transitions
  Bloc.observer = SimpleBlocObserver();

  runApp(const EncryptaApp());
}
