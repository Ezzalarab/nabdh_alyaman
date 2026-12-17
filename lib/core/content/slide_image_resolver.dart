import '../../core/files/file_url_resolver.dart';
import '../../presentation/resources/assets_manager.dart';

/// Resolves carousel slide entries from app-config to display paths/URLs.
class SlideImageResolver {
  const SlideImageResolver({FileUrlResolver? fileUrlResolver})
    : _fileUrlResolver = fileUrlResolver ?? const FileUrlResolver();

  final FileUrlResolver _fileUrlResolver;

  static const Map<String, String> knownAssets = {
    'blood_heart.png': ImageAssets.bloodHeart,
    'blood-donation-bag-heart.png': ImageAssets.bloodDonationBagHeart,
    'hands-donate.jpg': ImageAssets.handsDonate,
  };

  /// Other pictures that ship in assets/images and may be named in a config.
  static const _otherBundled = {'1.jpg'};

  String resolve(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return ImageAssets.bloodHeart;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    if (value.startsWith('assets/')) return value;
    final asset = knownAssets[value];
    if (asset != null) return asset;
    // Uploaded files are referenced by numeric file id (GET /files/{id}).
    if (RegExp(r'^\d+$').hasMatch(value)) {
      final fileUrl = _fileUrlResolver.resolve(value);
      if (fileUrl != null) return fileUrl;
    }
    return '${ImageAssets.imagePath}/$value';
  }

  /// Unknown bundled names have no picture, so they are dropped (they used
  /// to fall back to the first image and show it twice). Repeats are dropped
  /// too.
  List<String> resolveAll(List<String> slides) {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in slides) {
      final value = raw.trim();
      final isNumericFile = RegExp(r'^\d+$').hasMatch(value);
      final known =
          value.startsWith('http://') ||
          value.startsWith('https://') ||
          value.startsWith('assets/') ||
          isNumericFile ||
          knownAssets.containsKey(value) ||
          _otherBundled.contains(value);
      if (!known) continue;
      final resolved = resolve(value);
      if (seen.add(resolved)) out.add(resolved);
    }
    return out;
  }

  bool isNetworkUrl(String resolved) =>
      resolved.startsWith('http://') || resolved.startsWith('https://');

  bool isAssetPath(String resolved) => resolved.startsWith('assets/');
}
