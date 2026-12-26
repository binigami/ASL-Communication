// Runs the ASL Coms server.
//
//   cd server
//   dart pub get
//   dart run bin/server.dart                 # port 8080, data in data/db.json
//   dart run bin/server.dart --port 9000 --data /tmp/asl.json
//
// It prints the addresses to type into the app's "Server address" field.

import 'dart:io';

import 'package:asl_coms_server/asl_coms_server.dart';

Future<void> main(List<String> arguments) async {
  int port = 8080;
  String dataFile = 'data/db.json';
  for (int index = 0; index < arguments.length - 1; index++) {
    if (arguments[index] == '--port') {
      port = int.parse(arguments[index + 1]);
    } else if (arguments[index] == '--data') {
      dataFile = arguments[index + 1];
    }
  }

  AslComsServer server = await AslComsServer.start(
    port: port,
    dataFile: dataFile,
  );
  stdout.writeln('ASL Coms server listening on port ${server.port}');
  stdout.writeln('Data file: $dataFile');
  stdout.writeln('Server address for the app:');
  stdout.writeln('  Android emulator:   ws://10.0.2.2:${server.port}/ws');
  for (NetworkInterface face in await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  )) {
    for (InternetAddress address in face.addresses) {
      stdout.writeln(
        '  Phone on Wi-Fi (${face.name}): ws://${address.address}:${server.port}/ws',
      );
    }
  }
  stdout.writeln('Press Ctrl+C to stop.');

  ProcessSignal.sigint.watch().listen((ProcessSignal signal) async {
    await server.close();
    stdout.writeln('Stopped. Data saved.');
    exit(0);
  });
}
