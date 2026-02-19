import 'package:encrypt/encrypt.dart';
import 'package:encrypta/features/key_management/presentation/bloc/key_management_bloc.dart';
import 'package:encrypta/features/text_crypto/presentation/bloc/text_crypto_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TextEncryptionPage extends StatefulWidget {
  const TextEncryptionPage({super.key});

  @override
  State<TextEncryptionPage> createState() => _TextEncryptionPageState();
}

class _TextEncryptionPageState extends State<TextEncryptionPage> {
  final _inputController = TextEditingController();
  final _outputController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _inputController.dispose();
    _outputController.dispose();
    super.dispose();
  }

  void _clearFields() {
    _inputController.clear();
    _outputController.clear();
    context.read<TextCryptoBloc>().add(ResetTextCrypto()); // Reset BLoC state
    FocusScope.of(context).unfocus(); // Dismiss keyboard
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TextCryptoBloc, TextCryptoState>(
      listener: (context, state) {
        if (state is TextCryptoSuccess) {
          _outputController.text = state.result;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.isEncryption ? 'Encryption successful!' : 'Decryption successful!'),
                backgroundColor: Colors.green,
              ),
            );
        } else if (state is TextCryptoFailure) {
          _outputController.clear(); // Clear output on failure
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('Error: ${state.message}'), backgroundColor: Colors.red));
        } else if (state is TextCryptoProcessing) {
          _outputController.text = 'Processing...'; // Show processing state
        } else if (state is TextCryptoInitial) {
          // Optionally clear output when reset, handled by _clearFields now
          // _outputController.clear();
        }
      },
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            // Use ListView to prevent overflow on smaller screens
            children: [
              Text('Encrypt or Decrypt Text', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 20),
              TextFormField(
                controller: _inputController,
                decoration: const InputDecoration(
                  labelText: 'Input Text',
                  hintText: 'Enter text to encrypt or decrypt (Base64 for decryption)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter text';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Encrypt'),
                    onPressed: () => _performCryptoOperation(context, true),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.lock_open_outlined),
                    label: const Text('Decrypt'),
                    onPressed: () => _performCryptoOperation(context, false),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orangeAccent),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              BlocBuilder<TextCryptoBloc, TextCryptoState>(
                builder: (context, state) {
                  if (state is TextCryptoProcessing) {
                    return const Center(
                      child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()),
                    );
                  }
                  return const SizedBox.shrink(); // Hide progress otherwise
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _outputController,
                decoration: const InputDecoration(labelText: 'Output Text', border: OutlineInputBorder()),
                readOnly: true,
                maxLines: 5,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.copy),
                    label: const Text("Copy Output"),
                    onPressed:
                        _outputController.text.isNotEmpty
                            ? () {
                              Clipboard.setData(ClipboardData(text: _outputController.text));
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(const SnackBar(content: Text('Output copied to clipboard')));
                            }
                            : null, // Disable if no output
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    icon: const Icon(Icons.clear_all),
                    label: const Text("Clear All"),
                    onPressed: _clearFields,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _performCryptoOperation(BuildContext context, bool isEncrypt) {
    if (_formKey.currentState!.validate()) {
      final keyState = context.read<KeyManagementBloc>().state;
      if (keyState is KeyManagementLoaded) {
        final key = keyState.currentKey.key;
        final iv = keyState.currentKey.iv;
        final inputText = _inputController.text;

        // Basic check for decryption input (should ideally be proper Base64 validation)
        if (!isEncrypt && !RegExp(r'^[A-Za-z0-9+/=]+$').hasMatch(inputText)) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('Invalid input for decryption. Expected Base64 text.'),
                backgroundColor: Colors.orange,
              ),
            );
          return;
        }

        if (isEncrypt) {
          context.read<TextCryptoBloc>().add(EncryptRequested(text: inputText, key: key, iv: iv));
        } else {
          context.read<TextCryptoBloc>().add(DecryptRequested(text: inputText, key: key, iv: iv));
        }
      } else {
        // Should not happen if key management is working, but handle defensively
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: Encryption key not available. Please generate a key.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
