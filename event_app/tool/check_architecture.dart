import 'dart:io';

/// Dependency checks run in CI without another analyzer/plugin dependency.
void main() {
  final violations = <String>[];
  final directives = RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''');
  for (final file in Directory(
    'lib',
  ).listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart')) continue;
    final relative = file.path.replaceAll('\\', '/');
    for (final match in directives.allMatches(file.readAsStringSync())) {
      final uri = match.group(1)!;
      final target = uri.startsWith('package:event_app/')
          ? 'lib/${uri.substring('package:event_app/'.length)}'
          : uri.startsWith('package:') || uri.startsWith('dart:')
          ? uri
          : file.uri.resolve(uri).toFilePath().replaceAll('\\', '/');
      if (relative.contains('/domain/') &&
          (target.startsWith('package:') ||
              target.contains('/data/') ||
              target.contains('/presentation/') ||
              target.contains('/app/') ||
              target.contains('/design_system/'))) {
        violations.add('$relative: domain depends on $uri');
      }
      if (relative.contains('/presentation/') &&
          (target.contains('/data/') ||
              uri.startsWith('package:dio/') ||
              uri.startsWith('package:graphql'))) {
        violations.add('$relative: presentation depends on $uri');
      }
      if ((relative.startsWith('lib/core/') ||
              relative.startsWith('lib/design_system/')) &&
          target.contains('/features/')) {
        violations.add('$relative: shared foundation depends on $uri');
      }
      if (relative.startsWith('lib/features/')) {
        final ownFeature = relative.split('/')[2];
        final targetFeature = RegExp(r'/features/([^/]+)/(.+)')
            .firstMatch('/$target');
        if (targetFeature != null &&
            targetFeature.group(1) != ownFeature &&
            targetFeature.group(2)!.contains('/')) {
          violations.add('$relative: cross-feature private import $uri');
        }
      }
    }
  }
  if (violations.isNotEmpty) {
    stderr.writeln(violations.join('\n'));
    exitCode = 1;
  } else {
    stdout.writeln('Architecture boundaries passed.');
  }
}
