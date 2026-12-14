import { SpecTestGenerator } from "@supabase/sdk-spec-test-sync";

// The generator of supabase-flutter: what a spec test file and a stub look like in Dart. It only
// returns text. The sync of supabase/sdk decides what is missing and writes the files.
//
// Nothing formats what it returns, so the text has to pass `dart format -l 80` and
// `dart analyze --fatal-infos` as it is. `trailing_commas: preserve` in supabase_lints keeps the
// argument list of a stub split, so one layout fits an id of any length.
export class DartGenerator extends SpecTestGenerator {
  /** `auth.session.sign_out` is `session/sign_out_test.dart`, in the folder of its area. */
  path(capability) {
    return `${capability.group}/${capability.method}_test.dart`;
  }

  visitCapability(capability, { stubs, insertMarker }) {
    return `// Spec tests for ${capability.id}, scaffolded from supabase/sdk.
// The sync in \`tool/spec-tests\` adds stubs and owns the link above each test.
// Everything else is yours.

import 'package:supabase_test/spec_test.dart';

void main() {
${stubs.join("\n")}
  // ${insertMarker}
}
`;
  }

  // A scenario and a row of a scenario template get the same stub, so the visits of both are the
  // ones of the base class.
  visitTest(test) {
    const marks = [
      ...(test.backend === "mock" ? ["mock: true"] : []),
      "skip: SpecSkip.notImplemented",
    ];
    return `  // ${test.link}
  specTest(
    '${test.id}',
${marks.map((mark) => `    ${mark},`).join("\n")}
    () async {
      specTestNotImplemented();
    },
  );
`;
  }
}
