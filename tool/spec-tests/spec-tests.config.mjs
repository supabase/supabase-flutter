import { defineConfig } from "@supabase/spec-test-sync";
import { DartGenerator } from "./generator.mjs";
import { readSpecTests } from "./reader.mjs";

// What supabase-flutter tells the sync of supabase/sdk. Paths are relative to this file.
export default defineConfig({
  // A capability gets spec tests when its status here is `implemented` or `partially_implemented`.
  compliance: "../../sdk-compliance.yaml",
  generator: new DartGenerator(),
  reader: readSpecTests,
  // Capability area to the folder of its test files. Each area is a package of its own. An area
  // left out has no spec tests yet. Add it when the first spec of the area gets a `## Tests`
  // section. Its package then also needs the `spec` tag in its `dart_test.yaml`.
  output: {
    auth: "../../packages/supabase_auth/test/spec",
  },
});
