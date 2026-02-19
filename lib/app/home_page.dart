import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/logger.dart';
import '../features/file_crypto/presentation/bloc/file_crypto_bloc.dart';
import '../features/file_crypto/presentation/pages/file_encryption_page.dart';
import '../features/key_management/presentation/bloc/key_management_bloc.dart';
import '../features/key_management/presentation/widgets/key_display.dart';
import '../features/text_crypto/presentation/bloc/text_crypto_bloc.dart';
import '../features/text_crypto/presentation/pages/text_encryption_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Add listener to reset BLoC states when switching tabs
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        // Reset the BLoC of the tab *leaving* view? Or both? Resetting both is safer.
        logger.d("Tab changed, resetting crypto BLoCs");
        context.read<TextCryptoBloc>().add(ResetTextCrypto());
        context.read<FileCryptoBloc>().add(ResetFileCrypto());
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Encrypta - Secure Encryption Tool'),
        actions: [
          BlocBuilder<KeyManagementBloc, KeyManagementState>(
            builder: (context, state) {
              // Show refresh icon only if a key is loaded or error occurred
              bool showRefresh = state is KeyManagementLoaded || state is KeyManagementError;
              // Show progress indicator if loading
              bool isLoading = state is KeyManagementLoading;

              if (isLoading) {
                return const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                );
              }

              return IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Generate New Key',
                onPressed:
                    showRefresh
                        ? () {
                          // Add confirmation dialog?
                          showDialog(
                            context: context,
                            builder: (BuildContext ctx) {
                              return AlertDialog(
                                title: const Text('Generate New Key?'),
                                content: const Text(
                                  'Generating a new key will replace the current key for future operations. The old key remains in the database but will not be the default.',
                                ),
                                actions: <Widget>[
                                  TextButton(
                                    child: const Text('Cancel'),
                                    onPressed: () {
                                      Navigator.of(ctx).pop();
                                    },
                                  ),
                                  ElevatedButton(
                                    child: const Text('Generate'),
                                    onPressed: () {
                                      context.read<KeyManagementBloc>().add(GenerateNewKey());
                                      Navigator.of(ctx).pop();
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(const SnackBar(content: Text('Generating new key...')));
                                    },
                                  ),
                                ],
                              );
                            },
                          );
                        }
                        : null, // Disable if in initial state
              );
            },
          ),
          const SizedBox(width: 10),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.text_fields), text: 'Text Encryption'),
            Tab(icon: Icon(Icons.insert_drive_file_outlined), text: 'File Encryption'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Key Display Area - Common to both tabs
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0), child: KeyDisplay()),
          const Divider(),
          // Tab Content Area
          Expanded(
            child: TabBarView(controller: _tabController, children: const [TextEncryptionPage(), FileEncryptionPage()]),
          ),
        ],
      ),
    );
  }
}
