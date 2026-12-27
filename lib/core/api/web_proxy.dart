/// Certains serveurs de jw.org refusent les requêtes venant d'un autre site. Sur le web, elles
/// passent par un relais (`web_proxy/worker.js`), donné à la compilation :
/// `--dart-define=EVERARY_PROXY=https://…`.
library;

const webProxy = String.fromEnvironment('EVERARY_PROXY');

/// Hôtes sans autorisation pour les navigateurs. Les autres sont appelés directement.
const proxiedHosts = {'app.jw-cdn.org', 'cfp2.jw-cdn.org', 'cms-imgp.jw-cdn.org', 'www.jw.org', 'jw.org', 'wol.jw.org'};

/// L'adresse à appeler à la place de [uri], ou null si elle s'appelle directement.
String? proxiedUrl(Uri uri, {String proxy = webProxy}) {
  if (proxy.isEmpty || !proxiedHosts.contains(uri.host)) return null;
  final base = proxy.endsWith('/') ? proxy.substring(0, proxy.length - 1) : proxy;
  return '$base/${uri.host}${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
}
