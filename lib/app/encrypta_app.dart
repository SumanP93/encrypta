import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'home_page.dart';
import '../injection_container.dart' as di;
import '../features/key_management/presentation/bloc/key_management_bloc.dart';
import '../features/text_crypto/presentation/bloc/text_crypto_bloc.dart';
import '../features/file_crypto/presentation/bloc/file_crypto_bloc.dart';

class EncryptaApp extends StatelessWidget {
  const EncryptaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<KeyManagementBloc>(
          create: (_) => di.sl<KeyManagementBloc>()..add(LoadLastKey()), // Load key on start
        ),
        BlocProvider<TextCryptoBloc>(create: (_) => di.sl<TextCryptoBloc>()),
        BlocProvider<FileCryptoBloc>(create: (_) => di.sl<FileCryptoBloc>()),
      ],
      child: MaterialApp(
        title: 'Encrypta',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blueGrey,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          useMaterial3: true,
          brightness: Brightness.dark, // Modern dark theme
          // Define custom colors if needed
          // colorScheme: ColorScheme.fromSeed(seedColor: Colors.cyan, brightness: Brightness.dark),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            // fillColor: Colors.grey[800],
          ),
          cardTheme: CardThemeData(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            // color: Colors.grey[850]
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
        home: const HomePage(),
      ),
    );
  }
}
