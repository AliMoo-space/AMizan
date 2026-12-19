import 'package:flutter/services.dart';

/// Opens external HTTPS links (e.g. Portfolio, LinkedIn, GitHub) using a
/// lightweight native platform channel, avoiding extra third-party
/// dependencies. Returns `true` when the OS accepts the URL.
abstract class ExternalLinkService {
  Future<bool> openUrl(String url);
}

class PlatformExternalLinkService implements ExternalLinkService {
  static const MethodChannel _channel = MethodChannel(
    'com.ali.expensetracker/external_link',
  );

  @override
  Future<bool> openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    try {
      final opened =
          await _channel.invokeMethod<bool>('openUrl', <String, String>{
        'url': uri.toString(),
      });
      return opened ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
