import 'package:dio/dio.dart';

/// Le navigateur gère lui-même le réseau.
HttpClientAdapter createHttpAdapter() => HttpClientAdapter();
