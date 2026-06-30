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
        
        if (content.contains("import 'package:provider/provider.dart';")) {
          content = content.replaceAll("import 'package:provider/provider.dart';", "import 'package:get/get.dart';");
          changed = true;
        }
        
        // This regex catches Provider.of<T>(context, listen: false) and similar variants
        final regExp = RegExp(r'Provider\.of<([a-zA-Z0-9_]+)>\(context(?:,\s*listen:\s*(?:true|false))?\)');
        if (regExp.hasMatch(content)) {
          content = content.replaceAllMapped(regExp, (match) {
            return 'Get.find<${match.group(1)}>()';
          });
          changed = true;
        }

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
