import 'dart:io'; // For Platform checks
import 'package:encrypta/core/utils/logger.dart';
import 'package:encrypta/features/key_management/presentation/bloc/key_management_bloc.dart';
import 'package:encrypta/features/file_crypto/presentation/bloc/file_crypto_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p; // To handle paths

class FileEncryptionPage extends StatefulWidget {
  const FileEncryptionPage({super.key});

  @override
  State<FileEncryptionPage> createState() => _FileEncryptionPageState();
}

class _FileEncryptionPageState extends State<FileEncryptionPage> {
  String? _inputFilePath;
  String? _outputFilePath; // Can be suggested or picked

  Future<void> _pickFile(bool isInput) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles();

      if (result != null && result.files.single.path != null) {
        setState(() {
          if (isInput) {
            _inputFilePath = result.files.single.path;
            // Suggest an output path based on input
            _suggestOutputPath(_inputFilePath!, true); // Suggest encryption path initially
          } else {
            // Allow picking output file directly (less common for encryption)
            _outputFilePath = result.files.single.path;
          }
        });
        logger.d("Picked ${isInput ? 'input' : 'output'} file: ${isInput ? _inputFilePath : _outputFilePath}");
      } else {
        logger.w("File picking cancelled by user.");
        // User canceled the picker
      }
    } catch (e) {
      logger.e("Error picking file: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking file: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _pickSaveLocation(bool forEncryption) async {
    // Use FilePicker's save file dialog
    String? initialDirectory;
    String suggestedFileName;

    if (_inputFilePath != null) {
      initialDirectory = p.dirname(_inputFilePath!);
      suggestedFileName = _generateSuggestedOutputName(p.basename(_inputFilePath!), forEncryption);
    } else {
      suggestedFileName = forEncryption ? "encrypted_file.enc" : "decrypted_file";
    }

    try {
      String? result = await FilePicker.platform.saveFile(
        dialogTitle: 'Please select an output file:',
        fileName: suggestedFileName,
        initialDirectory: initialDirectory,
        // Optionally filter types:
        // type: FileType.custom,
        // allowedExtensions: ['enc'], // Example for encryption output
      );

      if (result != null) {
        setState(() {
          _outputFilePath = result;
        });
        logger.d("Selected save location: $_outputFilePath");
      } else {
        // User canceled the picker
        logger.w("Save file location selection cancelled.");
      }
    } catch (e) {
      logger.e("Error selecting save location: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error selecting save location: $e'), backgroundColor: Colors.red));
    }
  }

  String _generateSuggestedOutputName(String inputName, bool forEncryption) {
    final nameWithoutExt = p.basenameWithoutExtension(inputName);
    final ext = p.extension(inputName);

    if (forEncryption) {
      return '${nameWithoutExt}_encrypted$ext.enc'; // Add .enc
    } else {
      // Try to remove common encryption extensions or suffixes
      String decryptedName = nameWithoutExt;
      if (decryptedName.toLowerCase().endsWith('_encrypted')) {
        decryptedName = decryptedName.substring(0, decryptedName.length - 10);
      }
      String decryptedExt = ext == '.enc' ? '' : ext; // Remove .enc if present
      // If original extension was lost, maybe try common ones or leave blank
      if (decryptedExt.isEmpty && !nameWithoutExt.contains('.')) {
        // Heuristic: could be .txt, .pdf, .zip etc. Hard to guess.
        decryptedExt = ".decrypted"; // Add a placeholder extension
      }
      return '$decryptedName$decryptedExt';
    }
  }

  void _suggestOutputPath(String inputPath, bool forEncryption) {
    final dir = p.dirname(inputPath);
    final filename = p.basename(inputPath);
    final suggestedName = _generateSuggestedOutputName(filename, forEncryption);
    setState(() {
      _outputFilePath = p.join(dir, suggestedName);
    });
    logger.d("Suggested output path: $_outputFilePath");
  }

  void _clearPaths() {
    setState(() {
      _inputFilePath = null;
      _outputFilePath = null;
    });
    context.read<FileCryptoBloc>().add(ResetFileCrypto());
    logger.d("File paths cleared.");
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        // Use ListView for scrollability
        children: [
          Text('Encrypt or Decrypt File', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 20),

          // Input File Selection
          Card(
            child: ListTile(
              leading: const Icon(Icons.attach_file, color: Colors.blue),
              title: const Text('Select Input File'),
              subtitle: Text(_inputFilePath ?? 'No file selected'),
              trailing: ElevatedButton(onPressed: () => _pickFile(true), child: const Text('Browse...')),
            ),
          ),
          const SizedBox(height: 10),

          // Output File Selection
          Card(
            child: ListTile(
              leading: const Icon(Icons.save_alt, color: Colors.green),
              title: const Text('Select Output Location'),
              subtitle: Text(_outputFilePath ?? 'Location not set'),
              trailing: ElevatedButton(
                // Enable only if input is selected? Or allow setting anytime?
                onPressed: () => _pickSaveLocation(true), // Assume encryption initially for dialog title
                child: const Text('Save As...'),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Action Buttons
          BlocBuilder<FileCryptoBloc, FileCryptoState>(
            builder: (context, state) {
              bool isProcessing = state is FileCryptoProcessing;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Encrypt File'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                    onPressed:
                        isProcessing || _inputFilePath == null || _outputFilePath == null
                            ? null // Disable if processing or paths not set
                            : () => _performFileOperation(context, true),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.lock_open_outlined),
                    label: const Text('Decrypt File'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orangeAccent),
                    onPressed:
                        isProcessing || _inputFilePath == null || _outputFilePath == null
                            ? null // Disable if processing or paths not set
                            : () => _performFileOperation(context, false),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Progress and Result Display
          BlocBuilder<FileCryptoBloc, FileCryptoState>(
            builder: (context, state) {
              if (state is FileCryptoProcessing) {
                return Column(
                  children: [
                    LinearProgressIndicator(
                      value: state.progress, // Value between 0.0 and 1.0
                      minHeight: 10,
                      backgroundColor: Colors.grey[300],
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                    ),
                    const SizedBox(height: 8),
                    Text(state.message, textAlign: TextAlign.center),
                  ],
                );
              } else if (state is FileCryptoSuccess) {
                return Card(
                  color: Colors.green[100],
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline, color: Colors.green[800]),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            state.message, // Contains success message and output path
                            style: TextStyle(color: Colors.green[900]),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              } else if (state is FileCryptoFailure) {
                return Card(
                  color: Colors.red[100],
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red[800]),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Error: ${state.message}', style: TextStyle(color: Colors.red[900]))),
                      ],
                    ),
                  ),
                );
              } else {
                // Initial state
                return const SizedBox(height: 28); // Placeholder for progress bar height + text
              }
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.clear_all),
                label: const Text("Clear Selections"),
                onPressed: _clearPaths,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _performFileOperation(BuildContext context, bool isEncrypt) {
    if (_inputFilePath == null || _outputFilePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both input and output files.'), backgroundColor: Colors.orange),
      );
      return;
    }

    // Prevent overwriting input file
    if (_inputFilePath == _outputFilePath) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Input and output files cannot be the same.'), backgroundColor: Colors.red),
      );
      // Clear the output path to force user re-selection
      setState(() {
        _outputFilePath = null;
      });
      return;
    }

    final keyState = context.read<KeyManagementBloc>().state;
    if (keyState is KeyManagementLoaded) {
      final key = keyState.currentKey.key;
      final iv = keyState.currentKey.iv; // This IV will be prepended on encryption

      // Suggest a new output path based on the operation type before starting
      _suggestOutputPath(_inputFilePath!, isEncrypt);
      // Ask user to confirm the NEW suggested output path via Save As dialog
      _pickSaveLocation(isEncrypt).then((_) {
        // Check if output path was actually set by the dialog
        if (_outputFilePath == null) {
          logger.w("Output path selection was cancelled after operation start request.");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Operation cancelled: Output location not confirmed.'),
              backgroundColor: Colors.orange,
            ),
          );
          context.read<FileCryptoBloc>().add(ResetFileCrypto()); // Reset state if cancelled
          return; // Stop if user cancelled Save As
        }

        // Crucial check *after* potentially updating output path via Save As
        if (_inputFilePath == _outputFilePath) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Input and output files cannot be the same. Please choose a different save location.'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() {
            _outputFilePath = null;
          }); // Clear invalid path
          return;
        }

        // Proceed with the operation using the confirmed output path
        if (isEncrypt) {
          context.read<FileCryptoBloc>().add(
            EncryptFileRequested(inputPath: _inputFilePath!, outputPath: _outputFilePath!, key: key, iv: iv),
          );
        } else {
          context.read<FileCryptoBloc>().add(
            DecryptFileRequested(inputPath: _inputFilePath!, outputPath: _outputFilePath!, key: key, iv: iv),
          ); // IV is read from file in isolate, this one isn't used for decrypt
        }
      }); // End of .then() for _pickSaveLocation
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Encryption key not available. Please generate a key.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
