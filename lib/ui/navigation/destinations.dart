import 'package:fluent_ui/fluent_ui.dart';

import '../theme/wave_icons.dart';

/// Rebuilt navigation — music first, panels secondary.
///
/// Labels follow the Apple Music vocabulary (Listen Now / Library
/// collections / Downloaded); paths stay stable.
///
/// Layout:
/// - Top: Listen Now / Stats / Search (daily music use)
/// - Middle: Favorites / Playlists / Podcasts (your collections)
/// - Then: Downloaded
/// - Bottom (pinned): Friends / Settings
///
/// History stays routable but is not on the rail.
/// Mix Lab is a listen destination, so [/mixes] matches the loop above
/// before the fallback at the bottom of [waveActivePath].
class WaveDestination {
  final String path;
  final String label;
  final IconData icon;
  const WaveDestination(this.path, this.label, this.icon);
}

const waveListenDestinations = [
  WaveDestination('/home', 'Listen Now', WaveIcons.home),
  WaveDestination('/stats', 'Stats', WaveIcons.stats),
  WaveDestination('/search', 'Search', WaveIcons.search),
  WaveDestination('/mixes', 'Mix Lab', WaveIcons.mixes),
];

const waveCollectionDestinations = [
  WaveDestination('/liked', 'Favorites', WaveIcons.liked),
  WaveDestination('/playlists', 'Playlists', WaveIcons.playlists),
  WaveDestination('/podcasts', 'Podcasts', WaveIcons.podcasts),
];

const waveOfflineDestinations = [
  WaveDestination('/downloads', 'Downloaded', WaveIcons.downloads),
];

const waveSystemDestinations = [
  WaveDestination('/friends', 'Friends', WaveIcons.friends),
  WaveDestination('/settings', 'Settings', WaveIcons.settings),
];

List<WaveDestination> get allWaveDestinations => [
      ...waveListenDestinations,
      ...waveCollectionDestinations,
      ...waveOfflineDestinations,
      ...waveSystemDestinations,
    ];

String waveRoutePath(String location) => location.split('?').first;

String waveActivePath(String location) {
  final path = waveRoutePath(location);
  for (final d in allWaveDestinations) {
    if (path == d.path || path.startsWith('${d.path}/')) {
      return d.path;
    }
  }
  if (path.startsWith('/album')) return '/albums';
  if (path.startsWith('/artist')) return '/artists';
  if (path.startsWith('/now')) return '/home';
  if (path.startsWith('/history')) return '/stats';
  if (path.startsWith('/stats')) return '/stats';
  if (path.startsWith('/mixes')) return '/home';
  if (path.startsWith('/profile')) return '/friends';
  return '/home';
}
