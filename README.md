# 🔐 Encrypta — Secure Encryption Tool

> A professional, production-ready AES-256 encryption desktop application built with Flutter, following Clean Architecture and the BLoC pattern.

---

## 📖 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Architecture](#architecture)
- [How the App Works](#how-the-app-works)
  - [1. App Startup & Dependency Injection](#1-app-startup--dependency-injection)
  - [2. Key Management](#2-key-management)
  - [3. Text Encryption & Decryption](#3-text-encryption--decryption)
  - [4. File Encryption & Decryption](#4-file-encryption--decryption)
  - [5. Encrypted File Format](#5-encrypted-file-format)
- [BLoC State Flow](#bloc-state-flow)
  - [KeyManagementBloc](#keymanagementbloc)
  - [TextCryptoBloc](#textcryptobloc)
  - [FileCryptoBloc](#filecryptobloc)
- [Data Flow Diagram](#data-flow-diagram)
- [Getting Started](#getting-started)
  - [Prerequisites](#prerequisites)
  - [Installation](#installation)
  - [Running the App](#running-the-app)
- [Dependencies](#dependencies)
- [Error Handling](#error-handling)
- [Security Notes](#security-notes)

---

## Overview

**Encrypta** is a Flutter-based desktop encryption utility (primarily targeting Windows) that allows users to:

- Encrypt and decrypt **plain text** using AES-256-CBC
- Encrypt and decrypt **files of any type** with real-time progress tracking
- **Automatically generate and persist** secure AES-256 keys in a local SQLite database
- View, copy, and regenerate encryption keys at any time

The app is built with **Clean Architecture** principles — separating concerns into `data`, `domain`, and `presentation` layers — making it maintainable, testable, and scalable.

---

## Features

| Feature | Description |
|---|---|
| 🔑 Auto Key Generation | Generates a cryptographically secure AES-256 key + IV on first launch |
| 💾 Key Persistence | Keys stored in local SQLite DB, last used key loaded automatically on startup |
| 🔄 Key Regeneration | Generate a new key anytime via the refresh button with a confirmation dialog |
| 📋 Key Display & Copy | View current Key (Base64) and IV (Base64) with one-click copy |
| 📝 Text Encryption | Encrypt/decrypt any text; output is Base64-encoded ciphertext |
| 📁 File Encryption | Encrypt/decrypt any file type with chunk-based processing and progress bar |
| 🧵 Isolate Processing | File operations run in a separate Dart isolate — UI stays responsive |
| 📊 Progress Tracking | Real-time progress bar (0–100%) during file encryption/decryption |
| 🌑 Dark Theme | Modern Material 3 dark theme throughout |
| ⚠️ Error Handling | Descriptive error messages for invalid keys, corrupted files, padding errors, etc. |

---

## Tech Stack

| Layer | Technology |
|---|---|
| **UI Framework** | Flutter (Dart) + Material 3 |
| **State Management** | flutter_bloc / BLoC pattern |
| **Encryption** | `encrypt` ^5.0.3 (AES-256-CBC, PKCS7) |
| **Database** | `sqflite_common_ffi` (SQLite, desktop-compatible) |
| **Dependency Injection** | `get_it` (Service Locator) |
| **Functional Error Handling** | `dartz` (`Either<Failure, Success>`) |
| **File Picking** | `file_picker` |
| **Logging** | `logger` (PrettyPrinter) |
| **Equality** | `equatable` |
| **Path Utilities** | `path`, `path_provider` |

---

## Project Structure

```
lib/
├── main.dart                          # Entry point: DI init + BLoC observer setup
├── bloc_observer.dart                 # Global BLoC logger
├── injection_container.dart           # GetIt service locator registrations
│
├── app/
│   ├── encrypta_app.dart              # Root app widget + MultiBlocProvider
│   └── home_page.dart                 # Tab layout: Text | File + KeyDisplay
│
├── core/
│   ├── constants.dart                 # EncryptionAlgorithm enum, AES mode config
│   ├── error/
│   │   ├── exceptions.dart            # App-specific Exception types
│   │   └── failures.dart              # App-specific Failure types (Equatable)
│   ├── usecases/
│   │   └── usecase.dart               # Abstract UseCase<T,P> & StreamUseCase<T,P>
│   └── utils/
│       └── logger.dart                # Shared Logger instance
│
└── features/
    ├── key_management/
    │   ├── data/
    │   │   ├── datasources/key_local_data_source.dart  # SQLite CRUD
    │   │   ├── models/key_model.dart                   # KeyModel ↔ EncryptionKey
    │   │   └── repositories/key_repository_impl.dart   # Bridges data ↔ domain
    │   ├── domain/
    │   │   ├── entities/encryption_key.dart            # Core entity (key + iv + createdAt)
    │   │   ├── repositories/key_repository.dart        # Abstract repository
    │   │   └── usecases/
    │   │       ├── generate_and_save_key.dart
    │   │       └── get_last_used_key.dart
    │   └── presentation/
    │       ├── bloc/                                   # KeyManagementBloc + Events + States
    │       └── widgets/key_display.dart                # Key info card with copy buttons
    │
    ├── text_crypto/
    │   ├── domain/
    │   │   └── usecases/
    │   │       ├── encrypt_text.dart
    │   │       └── decrypt_text.dart
    │   └── presentation/
    │       ├── bloc/                                   # TextCryptoBloc + Events + States
    │       └── pages/text_encryption_page.dart         # Text encrypt/decrypt UI
    │
    └── file_crypto/
        ├── data/
        │   ├── datasources/crypto_data_source.dart     # Core AES logic (text + file, isolate)
        │   ├── models/crypto_models.dart               # FileProgress, FileResult models
        │   └── repositories/crypto_repository_impl.dart
        ├── domain/
        │   ├── repositories/crypto_repository.dart
        │   └── usecases/
        │       ├── encrypt_file.dart
        │       └── decrypt_file.dart
        └── presentation/
            ├── bloc/                                   # FileCryptoBloc + Events + States
            └── pages/file_encryption_page.dart         # File encrypt/decrypt UI + progress
```

---

## Architecture

Encrypta follows **Clean Architecture** with three distinct layers per feature:

```
┌────────────────────────────────────────────┐
│            PRESENTATION LAYER              │
│   Pages  ←→  BLoC  (Events / States)      │
└───────────────────┬────────────────────────┘
                    │ calls Use Cases
┌───────────────────▼────────────────────────┐
│              DOMAIN LAYER                  │
│   Entities │ Use Cases │ Repository Interfaces │
└───────────────────┬────────────────────────┘
                    │ implemented by
┌───────────────────▼────────────────────────┐
│               DATA LAYER                   │
│   Models │ Repository Impls │ Data Sources │
└────────────────────────────────────────────┘
```

- **Presentation** — Flutter widgets and BLoC classes. Only interact with domain Use Cases.
- **Domain** — Pure Dart. Contains business logic, entity definitions, abstract repository contracts, and use case classes.
- **Data** — Implements domain contracts. Handles SQLite, file I/O, and the `encrypt` package.

All inter-layer communication uses `dartz`'s `Either<Failure, T>` — every operation returns either a typed `Failure` (left) or a success value (right), preventing unhandled exceptions from propagating across layers.

---

## How the App Works

### 1. App Startup & Dependency Injection

**File:** `main.dart`, `injection_container.dart`

When the app launches, `main()` does the following in order:

1. Calls `WidgetsFlutterBinding.ensureInitialized()` to prepare the Flutter engine.
2. Calls `di.init()` — this registers all dependencies with the `GetIt` service locator:
   - `KeyLocalDataSourceImpl` → `KeyRepositoryImpl` → `GetLastUsedKey`, `GenerateAndSaveKey` → `KeyManagementBloc`
   - `CryptoDataSourceImpl` → `CryptoRepositoryImpl` → `EncryptText`, `DecryptText`, `EncryptFile`, `DecryptFile` → `TextCryptoBloc`, `FileCryptoBloc`
3. Sets `Bloc.observer = SimpleBlocObserver()` for global BLoC state transition logging.
4. Runs `EncryptaApp` — the root widget.

`EncryptaApp` wraps the entire widget tree in a `MultiBlocProvider`, making three BLoCs accessible to all descendants:
- `KeyManagementBloc` — immediately fires `LoadLastKey` on creation
- `TextCryptoBloc`
- `FileCryptoBloc`

---

### 2. Key Management

**Files:** `key_management/` feature folder

#### Key Generation

```
User taps "Refresh" → GenerateNewKey event
→ KeyManagementBloc._onGenerateNewKey()
→ GenerateAndSaveKey use case
→ KeyRepositoryImpl.generateAndSaveKey()
    → Key.fromSecureRandom(32)  // 256-bit AES key
    → IV.fromSecureRandom(16)   // 128-bit IV
    → KeyLocalDataSourceImpl.cacheKey()  // INSERT into SQLite
→ KeyManagementLoaded(newKey) state emitted
→ KeyDisplay widget rebuilds showing new key/IV
```

#### Key Loading on Startup

When the app starts, `LoadLastKey` is automatically dispatched:

```
App starts → LoadLastKey event
→ KeyManagementBloc._onLoadLastKey()
→ GetLastUsedKey use case
→ KeyRepositoryImpl.getLastUsedKey()
    → SQLite: SELECT * FROM keys ORDER BY created_at DESC LIMIT 1
    → If found → KeyManagementLoaded(key)
    → If NOT found → auto-dispatch GenerateNewKey (first launch)
```

#### Key Storage Schema (SQLite)

```sql
CREATE TABLE keys (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  key_value  TEXT NOT NULL,   -- AES-256 key in Base64
  iv_value   TEXT NOT NULL,   -- 128-bit IV in Base64
  created_at TEXT NOT NULL    -- ISO8601 timestamp
)
```

> **Note:** Old keys remain in the database when a new one is generated. Only the most recent (`ORDER BY created_at DESC LIMIT 1`) is loaded as the active key.

#### Key Display Widget

The `KeyDisplay` widget (shown at the top of every tab) reacts to `KeyManagementState`:

| State | Widget Output |
|---|---|
| `KeyManagementLoading` | Circular progress indicator |
| `KeyManagementLoaded` | Card with Key (Base64), IV (Base64), creation timestamp, copy buttons |
| `KeyManagementError` | Red error card with message |
| `KeyManagementInitial` | "Initializing key management..." placeholder |

---

### 3. Text Encryption & Decryption

**Files:** `text_crypto/` feature folder, `CryptoDataSourceImpl`

The text tab presents a simple input → output interface:

#### Encryption Flow

```
User types text → taps "Encrypt"
→ TextEncryptionPage._performCryptoOperation(isEncrypt: true)
→ Reads current key & IV from KeyManagementBloc state
→ Dispatches EncryptRequested(text, key, iv)
→ TextCryptoBloc._onEncryptRequested()
    → emit TextCryptoProcessing()  // Shows spinner
    → EncryptText use case → CryptoRepository.encryptText()
    → CryptoDataSourceImpl.encryptText()
        → Flutter compute() spawns a short-lived isolate:
            _encryptTextIsolate({plainText, keyBytes, ivBytes})
            → AES-CBC with PKCS7 padding
            → Returns encrypted.base64
→ emit TextCryptoSuccess(base64CipherText, isEncryption: true)
→ Output field populated, green SnackBar shown
```

#### Decryption Flow

```
User pastes Base64 cipher → taps "Decrypt"
→ Validates: input must match RegExp r'^[A-Za-z0-9+/=]+$'
→ Dispatches DecryptRequested(text, key, iv)
→ TextCryptoBloc._onDecryptRequested()
    → emit TextCryptoProcessing()
    → DecryptText use case → CryptoRepository.decryptText()
    → CryptoDataSourceImpl.decryptText()
        → Flutter compute() spawns isolate:
            _decryptTextIsolate({encryptedBase64, keyBytes, ivBytes})
            → AES-CBC decrypt → returns plaintext
→ emit TextCryptoSuccess(plainText, isEncryption: false)
→ Output field populated, green SnackBar shown
```

> ⚠️ If decryption fails due to a wrong key, IV, or padding error, the error message explicitly states `"Decryption failed. Invalid key, IV, or data (Padding Error)."` to aid debugging.

---

### 4. File Encryption & Decryption

**Files:** `file_crypto/` feature folder, `CryptoDataSourceImpl._fileCryptoIsolateEntry`

File operations are the most complex part of Encrypta. They run entirely inside a **dedicated Dart Isolate** to prevent UI blocking, communicating back via a `SendPort`/`ReceivePort` channel with real-time progress updates.

#### Step-by-Step: Encrypting a File

```
1. User taps "Browse..." → FilePicker opens → input file path set
2. App auto-suggests output path: "filename_encrypted.ext.enc"
3. User taps "Save As..." → confirms output save location
4. User taps "Encrypt File"
5. FileEncryptionPage._performFileOperation(isEncrypt: true)
   a. Reads KeyManagementBloc for current key & IV
   b. Dispatches EncryptFileRequested(inputPath, outputPath, key, iv)
6. FileCryptoBloc._onEncryptFileRequested()
   → EncryptFile use case → CryptoRepository.encryptFile()
   → CryptoDataSourceImpl.encryptFile()
       → Creates ReceivePort + StreamController<FileProgress>
       → Spawns Isolate with _fileCryptoIsolateEntry(params)
       → Returns progress stream

7. Inside Isolate (_fileCryptoIsolateEntry):
   a. Initializes AES-256-CBC Encrypter with PKCS7
   b. Verifies input file exists
   c. Creates output directory if needed
   d. WRITES IV (16 bytes) to start of output file  ← critical for decryption
   e. Reads input file in 1MB chunks:
      For each chunk:
        i.  Encrypt chunk bytes → AES-CBC encrypted bytes
        ii. Write 4-byte Big-Endian length prefix → output file
        iii.Write encrypted chunk bytes → output file
        iv. Send FileProgress(percentage, message) via SendPort
   f. Process any remaining bytes in the final buffer
   g. Flush and close output file
   h. Send FileResult(outputPath, "Encrypt completed successfully.") via SendPort
   i. Send "done" and exit isolate

8. Main isolate receives messages:
   - FileProgress → _FileCryptoProgressUpdate event → FileCryptoProcessing state
     → LinearProgressIndicator updates in real-time
   - FileResult (message starts with "Success:") → FileCryptoSuccess state
     → Green success card shown with output path
   - "Error:..." string → FileCryptoFailure state → Red error card shown
```

#### Step-by-Step: Decrypting a File

```
1. User selects encrypted file (.enc) as input
2. App auto-suggests output path by stripping "_encrypted" and ".enc"
3. User confirms output location
4. User taps "Decrypt File"
5. Dispatches DecryptFileRequested(inputPath, outputPath, key, iv)

6. Inside Isolate (_fileCryptoIsolateEntry, decrypt path):
   a. Opens input file with RandomAccessFile for byte-level seeking
   b. READ first 16 bytes → reconstruct IV (decryptionIV)
      ← This IV was written during encryption, NOT the one passed in params
   c. Loop while unread bytes remain:
      i.   Read 4 bytes → parse Big-Endian uint32 → encryptedChunkLength
      ii.  Read encryptedChunkLength bytes → encryptedBytes
      iii. Decrypt using AES-CBC and decryptionIV → decryptedBytes
      iv.  Write decryptedBytes to output file
      v.   Send FileProgress update
   d. Flush and close output file
   e. Send FileResult success message

7. FileCryptoSuccess state shown with output path
```

---

### 5. Encrypted File Format

The binary structure of a `.enc` file produced by Encrypta:

```
┌──────────────────────────────────────────────────────────┐
│  BYTES 0–15 (16 bytes)                                   │
│  IV (Initialization Vector, raw bytes)                   │
├──────────────────────────────────────────────────────────┤
│  CHUNK 1                                                 │
│  ┌────────────────────────────────────────────────────┐  │
│  │  4 bytes: Big-Endian uint32 = length of chunk 1   │  │
│  ├────────────────────────────────────────────────────┤  │
│  │  N bytes: AES-256-CBC encrypted data (chunk 1)    │  │
│  └────────────────────────────────────────────────────┘  │
├──────────────────────────────────────────────────────────┤
│  CHUNK 2 ... CHUNK N (same structure)                    │
└──────────────────────────────────────────────────────────┘
```

> Each plaintext chunk is up to **1 MB**. The final chunk may be smaller. AES-CBC with PKCS7 padding makes each encrypted chunk slightly larger than the original (padded to the next 16-byte block boundary).

---

## BLoC State Flow

### KeyManagementBloc

```
KeyManagementInitial
       │
       ▼  LoadLastKey (auto on app start)
KeyManagementLoading
       │
       ├──[key found]──────► KeyManagementLoaded(key)
       │                              │
       │                              ▼  GenerateNewKey (user taps refresh)
       │                     KeyManagementLoading
       │                              │
       │                              └──[success]──► KeyManagementLoaded(newKey)
       │
       └──[no key]──── auto dispatch GenerateNewKey ──► KeyManagementLoaded(newKey)
       │
       └──[error]──────► KeyManagementError(message)
```

### TextCryptoBloc

```
TextCryptoInitial
       │
       ▼  EncryptRequested / DecryptRequested
TextCryptoProcessing
       │
       ├──[success]──► TextCryptoSuccess(result, isEncryption: bool)
       └──[failure]──► TextCryptoFailure(message)
       
       ResetTextCrypto → TextCryptoInitial  (on tab switch)
```

### FileCryptoBloc

```
FileCryptoInitial
       │
       ▼  EncryptFileRequested / DecryptFileRequested
FileCryptoProcessing(progress: 0.0–1.0, message)
       │  (updates continuously via _FileCryptoProgressUpdate)
       │
       ├──[Success: message]──► FileCryptoSuccess(message)
       └──[Error: message]────► FileCryptoFailure(message)
       
       ResetFileCrypto → FileCryptoInitial  (on tab switch or clear)
```

---

## Data Flow Diagram

```
User Interaction (Widget)
        │
        ▼
   BLoC (Event)
        │
        ▼
   Use Case (Domain)
        │
        ▼
   Repository (Abstract)
        │
        ▼
   Repository Impl (Data)
        │
        ▼
   Data Source (SQLite / Encrypt package / Dart Isolate)
        │
        ▼
   Either<Failure, T>  ──────────────────────────────────┐
                                                          │
   Repository Impl wraps result                          │
        │                                                 │
        ▼                                                 │
   BLoC emits new State  ◄────────────────────────────────┘
        │
        ▼
   Widget rebuilds (BlocBuilder / BlocListener)
```

---

## Getting Started

### Prerequisites

- Flutter SDK `^3.7.0`
- Dart SDK `^3.7.0`
- Windows (primary target), Linux, or macOS for desktop support
- A C++ build toolchain (for `sqflite_common_ffi` on desktop)

### Installation

```bash
# 1. Clone the repository
git clone https://github.com/your-username/encrypta.git
cd encrypta

# 2. Install Flutter dependencies
flutter pub get

# 3. Ensure desktop support is enabled
flutter config --enable-windows-desktop
# or
flutter config --enable-linux-desktop
# or
flutter config --enable-macos-desktop
```

### Running the App

```bash
# Run on Windows
flutter run -d windows

# Run on Linux
flutter run -d linux

# Run on macOS
flutter run -d macos

# Build release executable (Windows example)
flutter build windows --release
```

The built executable will be at:
```
build/windows/x64/runner/Release/encrypta.exe
```

---

## Dependencies

```yaml
dependencies:
  flutter_bloc: ^9.1.0      # BLoC state management
  bloc: ^9.0.0              # Core BLoC library
  equatable: ^2.0.7         # Value equality for states/events
  encrypt: ^5.0.3           # AES-256 encryption engine
  sqflite_common_ffi: ^2.3.5 # SQLite on desktop (Windows/Linux/macOS)
  path_provider: ^2.1.5     # App documents directory
  path: ^1.9.1              # File path manipulation
  file_picker: ^9.2.3       # Native file/folder picker dialog
  intl: ^0.20.2             # Date/time formatting in KeyDisplay
  get_it: ^8.0.3            # Service locator (DI)
  logger: ^2.5.0            # Colorized, structured logging
  dartz: ^0.10.1            # Functional Either<L,R> error handling
```

---

## Error Handling

Encrypta uses a layered error handling strategy:

| Layer | Mechanism |
|---|---|
| Data Source | Throws typed `Exception` subclasses (`CryptoException`, `CacheException`, `FileSystemException`, `DatabaseException`) |
| Repository | Catches exceptions, returns `Left(Failure)` via `Either` |
| Use Case | May add additional validation, returns `Left(Failure)` for invalid params |
| BLoC | Calls `.fold()` on `Either`, emits error states |
| Widget | `BlocBuilder`/`BlocListener` shows red error cards or SnackBars |

**Common errors handled:**
- Wrong key or IV → `"Decryption failed. Invalid key, IV, or data (Padding Error)."`
- Corrupted file → `"Corrupted file: Invalid chunk length found"` / `"Not enough bytes..."`
- File not found → `"Input file not found: [path]"`
- Input = Output path → `"Input and output paths cannot be the same."`
- No key available → `"Error: Encryption key not available. Please generate a key."`
- Database failure → `"Failed to save/retrieve key: [detail]"`

---

## Security Notes

> ⚠️ **Important information for users:**

1. **Key storage is local and unencrypted** — Keys are stored as Base64 strings in a plain SQLite database in your app documents folder. Do not rely solely on this app for high-security use cases without additional OS-level protection.

2. **IV reuse** — The same IV is used for all chunks within a single file encryption operation. While functional, rotating the IV per chunk would improve security for large files in a future version.

3. **Key backup** — Once a new key is generated, data encrypted with the old key **cannot be decrypted** without that old key. Always back up your key (Base64) and IV (Base64) before regenerating.

4. **Algorithm** — AES-256-CBC with PKCS7 padding. The `encrypt` package's default mode. CBC mode is widely supported and battle-tested.

5. **No password protection** — The app currently has no passphrase/PIN layer. Anyone with access to your device and app documents folder can read the stored keys.

📄 License

This project is for personal & educational use.

Built with ❤️ using Flutter and Clean Architecture.