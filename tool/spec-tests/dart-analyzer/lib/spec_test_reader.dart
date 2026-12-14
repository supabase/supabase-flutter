/// The reader of supabase-flutter: finds the spec tests in the text of a Dart
/// test file. The sync and the check of supabase/sdk see the spec tests of
/// this repository only through it, so a test it misses does not exist for
/// them.
///
/// A spec test is a call of `specTest` from
/// `package:supabase_test/spec_test.dart`. Its forms:
///
/// ```dart skip
/// specTest('<id>', ...)                                            // implemented
/// specTest('<id>', skip: SpecSkip.notImplemented, ...)             // not_implemented
/// specTest('<id>', skip: SpecSkip.notApplicable('<reason>'), ...)  // not_applicable
/// specTest('<id>', skip: SpecSkip.pending('<issue>'), ...)         // pending
/// specTest('<id>', mock: true, ...)                                // backend mock
/// ```
///
/// The text is parsed with the analyzer package and not resolved, so a file
/// reads the same wherever it is.
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

/// The spec tests in [text], the text of a Dart test file, in the order of
/// the file. Each is a `FoundTest` of `@supabase/sdk-spec-test-sync`, as
/// JSON.
///
/// Throws a [FormatException] when [text] does not parse: a test that cannot
/// be read must not go missing without a word.
List<Map<String, Object?>> readSpecTests(String text) {
  final parsed = parseString(content: text, throwIfDiagnostics: false);
  final error = parsed.errors.firstOrNull;
  if (error != null) {
    final line = parsed.lineInfo.getLocation(error.offset).lineNumber;
    throw FormatException('Line $line does not parse: ${error.message}');
  }
  final visitor = _SpecTestVisitor(parsed.lineInfo);
  parsed.unit.accept(visitor);
  return visitor.tests;
}

class _SpecTestVisitor extends RecursiveAstVisitor<void> {
  _SpecTestVisitor(this._lineInfo);

  final LineInfo _lineInfo;
  final tests = <Map<String, Object?>>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final arguments = node.argumentList.arguments;
    final id = arguments.firstOrNull?.argumentExpression;
    // `suite.specTest(...)` is the method of something else, and an id that
    // is no plain string is not one the sync could have written.
    if (node.methodName.name == 'specTest' &&
        node.target == null &&
        id is StringLiteral &&
        id.stringValue != null) {
      final named = {
        for (final argument in arguments.whereType<NamedArgument>())
          argument.name.lexeme: argument.argumentExpression,
      };
      final mock = named['mock'];
      tests.add({
        'id': id.stringValue,
        ..._stateOf(named['skip']),
        'backend': mock is BooleanLiteral && mock.value ? 'mock' : 'stack',
        'line': _lineInfo.getLocation(id.offset).lineNumber,
      });
    }
    super.visitMethodInvocation(node);
  }

  /// The state the `skip` argument of a test gives it, with the reason or
  /// the issue as its detail.
  Map<String, Object?> _stateOf(Expression? skip) {
    if (skip == null) return {'state': 'implemented'};
    // Nothing is resolved, so `SpecSkip.pending('...')` is a method call, and
    // with `const` before it the call of a constructor.
    final (member, arguments) = switch (skip) {
      MethodInvocation(:final target, :final methodName, :final argumentList) =>
        ('${target?.toSource()}.${methodName.name}', argumentList.arguments),
      InstanceCreationExpression(:final constructorName, :final argumentList) =>
        (constructorName.toSource(), argumentList.arguments),
      _ => (skip.toSource(), null),
    };
    final state = switch (member) {
      'SpecSkip.notApplicable' => 'not_applicable',
      'SpecSkip.pending' => 'pending',
      // `SpecSkip.notImplemented`, and a `skip` that names no member of
      // `SpecSkip`, such as a variable. That test does not run either, so
      // it is not counted as one that does.
      _ => 'not_implemented',
    };
    if (state == 'not_implemented') return {'state': state};
    // With an argument that is no plain string there is no detail, and the
    // check asks for it.
    final detail = switch (arguments?.firstOrNull?.argumentExpression) {
      StringLiteral(:final stringValue) => stringValue,
      _ => null,
    };
    return {'state': state, 'detail': ?detail};
  }
}
