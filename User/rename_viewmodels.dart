import 'dart:io';

void main() {
  final dir = Directory('lib');
  final testDir = Directory('test');
  
  void processDir(Directory directory) {
    if (!directory.existsSync()) return;
    for (final entity in directory.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        String content = entity.readAsStringSync();
        bool changed = false;
        
        final regExp = RegExp(r'ViewModel');
        if (regExp.hasMatch(content)) {
          content = content.replaceAll('ViewModel', 'Controller');
          changed = true;
        }

        // Fix the imports since viewmodel filenames are still _viewmodel.dart
        // E.g. import '../viewmodels/auth_viewmodel.dart'; is correct for the file name
        // Wait, if I replace ViewModel, the import paths '...viewmodel.dart' will remain unaffected because
        // they are lowercase `_viewmodel.dart`. So that's perfect.
        // What about lowerCamelCase like `authViewModel`? It will become `authController` automatically if I do `ViewModel` -> `Controller`.
        
        if (changed) {
          entity.writeAsStringSync(content);
          print('Updated ${entity.path}');
        }
      }
    }
  }

  processDir(dir);
  processDir(testDir);
}
