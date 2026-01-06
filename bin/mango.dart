import 'dart:io';

import 'package:flutter_code_gen/src/cli/command_runner.dart';

Future<void> main(List<String> arguments) async {
  final code = await runCli(arguments);
  if (code != 0) {
    exit(code);
  }
}


