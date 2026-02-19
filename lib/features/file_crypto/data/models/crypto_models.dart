import 'package:equatable/equatable.dart';

// Using doubles for progress 0.0 to 1.0
class FileProgress extends Equatable {
  final double percentage; // 0.0 to 1.0
  final String message;

  const FileProgress({required this.percentage, required this.message});

  @override
  List<Object?> get props => [percentage, message];
}

class FileResult extends Equatable {
  final String outputPath;
  final String message;

  const FileResult({required this.outputPath, required this.message});

  @override
  List<Object?> get props => [outputPath, message];
}
