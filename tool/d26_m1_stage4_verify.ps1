# D26-M1 R01-R07, verify PATCH after copy/replace, no database writes.
# Run from root campus_app with Flutter in PATH.
$ErrorActionPreference = 'Stop'
if (-not (Test-Path '.\pubspec.yaml')) { throw 'Jalankan dari root campus_app.' }
$dart = @(
  'lib/features/attendance/attendance_page.dart',
  'lib/features/attendance/attendance_repository.dart',
  'lib/features/attendance/attendance_stage1_rules.dart',
  'lib/features/chatbot/campus_chat_repository.dart',
  'lib/features/chatbot/campus_chat_answers.dart',
  'test/attendance_stage3_regression_test.dart',
  'test/attendance_chat_intent_test.dart',
  'test/attendance_editor_widget_regression_test.dart'
)
Write-Host 'FORMAT patch Dart files' -ForegroundColor Cyan
dart format @dart
if ($LASTEXITCODE -ne 0) { throw 'dart format failed' }
Write-Host 'FLUTTER ANALYZE' -ForegroundColor Cyan
flutter analyze
if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed' }
Write-Host 'TARGETED REGRESSION TESTS' -ForegroundColor Cyan
flutter test test/attendance_stage3_regression_test.dart test/attendance_chat_intent_test.dart test/attendance_editor_widget_regression_test.dart
if ($LASTEXITCODE -ne 0) { throw 'Targeted regression failed' }
Write-Host 'FULL FLUTTER TEST' -ForegroundColor Cyan
flutter test
if ($LASTEXITCODE -ne 0) { throw 'flutter test failed' }
Write-Host 'All commands executed so far passed. Builds are a separate gate.' -ForegroundColor Green
