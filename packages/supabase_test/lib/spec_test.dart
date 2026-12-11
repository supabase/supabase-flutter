/// `specTest` and `SpecSkip`, for the spec tests of the packages in this
/// repository: the tests of the scenarios in the capability specs of
/// supabase/sdk.
///
/// This library is not published. `.pubignore` leaves it and
/// `lib/src/repo_only/` out of the package, so it may import `package:test`,
/// which is a dev dependency here.
library;

export 'src/repo_only/spec_test.dart';
