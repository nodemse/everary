import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

/// `Isolate.run`, ou un simple appel sur le web, qui n'a pas d'isolates.
Future<R> runInBackground<R>(FutureOr<R> Function() computation) =>
    kIsWeb ? Future<R>(computation) : Isolate.run(computation);
