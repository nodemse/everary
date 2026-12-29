import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:everary/core/constants/constants.dart';
import 'package:everary/core/utils/network_utils.dart';

/// Lit et enregistre `api/app_config.json` sur GitHub (écran administrateur).
///
/// La protection réelle est le jeton GitHub : sans lui, rien ne peut être modifié. Il est gardé dans le
/// coffre du téléphone et n'est jamais écrit dans le dépôt.
class AppConfigEditor {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _tokenKey = 'admin_github_token';
  static const String _url =
      'https://api.github.com/repos/${Constants.githubOwner}/${Constants.appRepo}/contents/api/app_config.json';

  static Future<String> token() async => await _storage.read(key: _tokenKey) ?? '';

  static Future<void> saveToken(String value) => value.trim().isEmpty
      ? _storage.delete(key: _tokenKey)
      : _storage.write(key: _tokenKey, value: value.trim());

  static Options _options(String token) => Options(headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/vnd.github+json',
      });

  /// Le fichier actuel : contenu, empreinte (pour ne rien écraser) et texte brut.
  static Future<({Map<String, dynamic> json, String sha, String raw})> load() async {
    ensureNetworkAllowed();
    final response = await Dio().get(_url, queryParameters: {'ref': 'main'}, options: _options(await token()));
    final data = response.data as Map;
    final raw = utf8.decode(base64.decode('${data['content']}'.replaceAll('\n', '')));
    return (json: jsonDecode(raw) as Map<String, dynamic>, sha: '${data['sha']}', raw: raw);
  }

  /// Reporte sur [latest] les réglages modifiables de [edited]. La version publiée et les liens de
  /// téléchargement, écrits à chaque release, ne sont jamais touchés.
  static Map<String, dynamic> merge(Map<String, dynamic> latest, Map<String, dynamic> edited) {
    final result = jsonDecode(jsonEncode(latest)) as Map<String, dynamic>;
    for (final key in const ['messages', 'memorials', 'teachingToolbox']) {
      if (edited[key] != null) result[key] = edited[key];
    }
    final app = result.putIfAbsent('app', () => <String, dynamic>{}) as Map;
    final source = edited['app'] as Map? ?? const {};
    for (final key in const [
      'enabled', 'mandatory', 'adminOnlyUpdate', 'minSupportedVersion', 'disabledMessage', 'blacklistedDevices',
    ]) {
      if (source.containsKey(key)) app[key] = source[key];
    }
    return result;
  }

  /// Enregistre [edited] et renvoie le fichier tel qu'il est maintenant publié.
  static Future<Map<String, dynamic>> save(Map<String, dynamic> edited) async {
    final current = await load();
    final result = merge(current.json, edited);
    final indent = RegExp(r'\n([ \t]+)').firstMatch(current.raw)?[1] ?? '  ';
    final text = '${JsonEncoder.withIndent(indent).convert(result)}\n';
    await Dio().put(_url, options: _options(await token()), data: {
      'message': "Configuration modifiée depuis l'application",
      'content': base64.encode(utf8.encode(text)),
      'sha': current.sha,
      'branch': 'main',
    });
    return result;
  }
}
