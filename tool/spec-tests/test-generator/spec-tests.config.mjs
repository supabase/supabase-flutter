import { defineConfig } from "@supabase/sdk-spec-test-sync";
import { DartGenerator } from "./generator.mjs";

// What supabase-flutter tells the sync of supabase/sdk. Paths are relative to this file.
export default defineConfig({
  // A capability gets spec tests when its status here is `implemented` or `partially_implemented`.
  compliance: "../../../sdk-compliance.yaml",
  generator: new DartGenerator(),
  // The reader is the Dart program in ../dart-analyzer. The sync adds the paths of the test files
  // to read, and the program prints their spec tests as JSON.
  reader: { command: ["dart", "../dart-analyzer/bin/read_spec_tests.dart"] },
  // Capability area to the folder of its test files. Each area is a package of its own. An area
  // left out has no spec tests yet. Add it when the first spec of the area gets a `## Tests`
  // section. Its package then also needs the `spec` tag in its `dart_test.yaml`.
  output: {
    auth: "../../../packages/supabase_auth/test/spec",
  },
});
