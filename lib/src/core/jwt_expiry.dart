import 'dart:convert';

/// Returns true when [token] is a JWT whose `exp` claim is in the past (or
/// missing/unreadable). Used to drop stale Assessor sessions before they fire
/// authenticated API calls that the Live backend answers with empty HTTP 403.
bool isJwtExpired(String token, {DateTime? now}) {
  final parts = token.split('.');
  if (parts.length < 2 || parts[1].isEmpty) return true;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final payload =
        jsonDecode(utf8.decode(base64Url.decode(normalized))) as Map;
    final exp = payload['exp'];
    if (exp is! num) return true;
    final expiry = DateTime.fromMillisecondsSinceEpoch(
      (exp * 1000).round(),
      isUtc: true,
    );
    return !expiry.isAfter((now ?? DateTime.now()).toUtc());
  } catch (_) {
    return true;
  }
}
