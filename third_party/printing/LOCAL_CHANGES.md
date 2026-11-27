# campus_app Material compatibility patch

Upstream: printing 5.15.1, https://pub.dev/packages/printing/versions/5.15.1
Source copied from the resolved Pub cache on 27 November 2026. Apache-2.0 license
and original notices are preserved. This is a local patch, not an upstream release.

Scope:
- Eight Dart library imports changed from flutter/material.dart to
  material_ui/material_ui.dart. No printing, rasterization, preview, networking,
  storage, native platform, or PDF security behavior changed.
- pubspec adds material_ui 1.11.1, sets publish_to: none, and omits the publication
  screenshot metadata (the example image is not bundled).
- Native plugin registrations, sources, resources, and upstream dependency
  constraints are intact. The upstream analyzer configuration is unchanged;
  no deprecation suppression was added for this migration.
- Example app, upstream test directory and publication image are not copied.
  App-level verification lives in test/material_pdf_compatibility_test.dart.

The root app uses an explicit path dependency, not an override or a modified global
Pub cache. This keeps builds reproducible and leaves other projects unaffected.
The two deprecated MaterialUiCompatibilityBridge wrappers have been removed.
Review upstream releases for native/security fixes; return to a hosted dependency
once a compatible Material package migration is released and validated.

Validation pending user-run analyzer/widget tests and Planning 8 device PDF/build
checks. Do not interpret the preserved upstream version as proof of local validation.
