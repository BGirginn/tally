import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

final class AccountAuthConfig {
  AccountAuthConfig._(this.url, this.publishableKey, this.channel);

  final Uri url;
  final String publishableKey;
  final String channel;

  factory AccountAuthConfig.parse(
    String url,
    String publishableKey,
    String channel,
  ) {
    final origin = Uri.tryParse(url);
    final local =
        origin != null &&
        kDebugMode &&
        channel == 'dev' &&
        const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(origin.host);
    if (origin == null ||
        !origin.hasAuthority ||
        origin.host.isEmpty ||
        (origin.scheme != 'https' && !(local && origin.scheme == 'http')) ||
        origin.userInfo.isNotEmpty ||
        origin.hasQuery ||
        origin.hasFragment ||
        (origin.path.isNotEmpty && origin.path != '/') ||
        !const {'dev', 'staging', 'prod'}.contains(channel) ||
        !_isPublicKey(publishableKey)) {
      throw const FormatException('Invalid account service configuration.');
    }

    return AccountAuthConfig._(
      Uri.parse(origin.origin),
      publishableKey,
      channel,
    );
  }

  String get storageScope =>
      sha256.convert(utf8.encode('$channel|${url.origin}')).toString();

  Uri get callback => Uri(
    scheme: 'dev.tallyapp.tally',
    host: 'auth',
    path: '/$channel/callback',
  );

  bool acceptsCallback(Uri uri) {
    if (uri.scheme != callback.scheme ||
        uri.host != callback.host ||
        uri.path != callback.path ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment) {
      return false;
    }
    final codes = uri.queryParametersAll['code'];
    return codes != null &&
        codes.length == 1 &&
        codes.single.isNotEmpty &&
        !uri.queryParameters.containsKey('access_token') &&
        !uri.queryParameters.containsKey('refresh_token');
  }

  static bool _isPublicKey(String value) {
    if (RegExp(r'^sb_publishable_[A-Za-z0-9_-]+$').hasMatch(value)) {
      return true;
    }
    try {
      final parts = value.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return payload is Map && payload['role'] == 'anon';
    } on FormatException {
      return false;
    }
  }
}
