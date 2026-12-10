import 'dart:io';

// Only keys read by the app (lib/core/supabase/supabase_service.dart).
// Empty Supabase values keep CI and Pages builds in mock-only mode.
const _ciEnv = '''
SUPABASE_URL=
SUPABASE_PUBLISHABLE_KEY=
SUPABASE_OAUTH_REDIRECT_URL=
''';

const _envFiles = <String>[
  '.env',
  '.env-development',
  '.env-staging',
  '.env-production',
];

void main() {
  for (final path in _envFiles) {
    File(path).writeAsStringSync(_ciEnv);
  }

  stdout.writeln('Created non-secret placeholder environment files for CI.');
}
