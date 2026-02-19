import 'package:encrypta/features/key_management/presentation/bloc/key_management_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class KeyDisplay extends StatelessWidget {
  const KeyDisplay({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<KeyManagementBloc, KeyManagementState>(
      builder: (context, state) {
        if (state is KeyManagementLoaded) {
          final key = state.currentKey;
          final dateFormat = DateFormat.yMMMd().add_jms(); // Format date nicely

          return Card(
            elevation: 2.0,
            margin: const EdgeInsets.symmetric(vertical: 8.0),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current Encryption Key (AES-256)', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _buildKeyRow(context, 'Key (Base64):', key.keyBase64),
                  const SizedBox(height: 4),
                  _buildKeyRow(context, 'IV (Base64):', key.ivBase64),
                  const SizedBox(height: 8),
                  Text('Generated: ${dateFormat.format(key.createdAt)}', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          );
        } else if (state is KeyManagementLoading) {
          return const Center(child: CircularProgressIndicator());
        } else if (state is KeyManagementError) {
          return Card(
            color: Colors.red[100],
            margin: const EdgeInsets.symmetric(vertical: 8.0),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Error loading key: ${state.message}', style: TextStyle(color: Colors.red[900])),
            ),
          );
        } else {
          return const Card(
            margin: EdgeInsets.symmetric(vertical: 8.0),
            child: Padding(padding: EdgeInsets.all(16.0), child: Text('Initializing key management...')),
          ); // Initial or other states
        }
      },
    );
  }

  Widget _buildKeyRow(BuildContext context, String label, String value) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Expanded(
          child: SelectableText(value, style: const TextStyle(fontFamily: 'monospace'), maxLines: 1, minLines: 1),
        ),
        IconButton(
          icon: const Icon(Icons.copy, size: 18),
          tooltip: 'Copy $label',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label copied to clipboard')));
          },
        ),
      ],
    );
  }
}
