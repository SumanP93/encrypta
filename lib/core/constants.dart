import 'package:encrypt/encrypt.dart';

// Encryption Algorithm constants (match keys in encrypt package)
enum EncryptionAlgorithm { AES } // Extend this as needed

extension EncryptionAlgorithmExtension on EncryptionAlgorithm {
  String get name {
    switch (this) {
      case EncryptionAlgorithm.AES:
        return 'AES (CBC/PKCS7)'; // Defaulting to CBC with PKCS7 padding
      // Add other algorithms here if the encrypt package supports more easily
    }
  }

  // You might add methods here to get default key lengths, IV lengths, etc.
  int get defaultKeyLength => 32; // For AES-256
  int get defaultIvLength => 16; // For AES
}

// Default AES mode - Using CBC for this example. CTR is often better for files.
// Note: The 'encrypt' package uses CBC with PKCS7 padding by default for AES.
final defaultAesMode = AESMode.cbc;
