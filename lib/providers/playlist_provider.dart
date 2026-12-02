// lib/providers/playlist_provider.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

enum SongSortOption { title, artist, album, dateAdded, duration }

enum RepeatModeOption { off, all, one }

enum ArtworkShapeOption { rounded, square, vinyl }

class ArtworkPalette {
  final Color vibrant;
  final Color muted;
  final Color darkBackground;

  const ArtworkPalette({
    required this.vibrant,
    required this.muted,
    required this.darkBackground,
  });
}

class LyricLine {
  final Duration timestamp;
  final String text;

  const LyricLine({required this.timestamp, required this.text});
}

class PlaylistProvider extends ChangeNotifier {
  static const MethodChannel _mediaChannel = MethodChannel(
    'com.example.wavvy/media_control',
  );

  static const Map<String, List<double>> eqPresets = {
    'Normal': [0.0, 0.0, 0.0, 0.0, 0.0],
    'Bass Boost': [0.75, 0.50, 0.0, 0.10, 0.20],
    'Rock': [0.55, 0.30, -0.15, 0.35, 0.60],
    'Pop': [-0.10, 0.30, 0.55, 0.25, -0.10],
    'Electrónica': [0.65, 0.40, -0.20, 0.30, 0.70],
    'Vocal': [-0.25, 0.15, 0.65, 0.45, 0.0],
    'Clásica': [0.40, 0.25, -0.10, 0.30, 0.45],
  };

  final OnAudioQuery _audioQuery = OnAudioQuery();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final Random _random = Random();

  // Biblioteca general vs Cola de reproducción activa
  List<SongModel> _allSongs = [];
  List<SongModel> _activeQueue = [];
  String _queueTitle = 'Todas las pistas';

  final Set<int> _favoriteIds = {};
  final List<int> _recentlyPlayedIds = [];
  final Map<int, int> _playCounts = {};
  final Map<String, List<int>> _customPlaylists = {};
  final Map<int, String> _customLyrics = {};

  // Última canción recordada al abrir la app
  int? _savedLastSongId;
  int _savedLastPositionMs = 0;
  bool _restoredInitialSong = false;

  // Caché de paletas y bytes de carátula por ID de canción
  final Map<int, ArtworkPalette> _paletteCache = {};
  final Map<int, Uint8List> _artworkBytesCache = {};

  // Estado de carga y permisos
  bool _isLoading = true;
  bool _hasPermission = false;
  String? _errorMessage;

  // Búsqueda y ordenamiento
  String _searchQuery = '';
  SongSortOption _sortOption = SongSortOption.title;
  bool _sortAscending = true;

  // --- CONFIGURACIONES PERSONALIZABLES DEL USUARIO ---
  Color _manualAccentColor = const Color(0xFF8B5CF6);
  bool _useDynamicColors = true;
  bool _pureAmoledBlack = false;
  ArtworkShapeOption _artworkShape = ArtworkShapeOption.rounded;
  bool _showWaveVisualizer = true;
  bool _showAudioBadge = true;
  bool _showNotificationControls = true;
  bool _pauseOnHeadphonesUnplugged = true;
  bool _restartOnPrevious = true;
  bool _smoothFadeTransition = true;
  int _minSongDurationSeconds = 5;

  // --- ECUALIZADOR Y EFECTOS DE AUDIO ---
  bool _eqEnabled = false;
  String _eqPresetName = 'Normal';
  List<double> _eqBands = [0.0, 0.0, 0.0, 0.0, 0.0];
  int _bassBoostStrength = 0; // 0 a 1000
  int _virtualizerStrength = 0; // 0 a 1000
  double _playerVolume = 1.0;

  ArtworkPalette? _currentArtworkPalette;

  // Estado de reproducción
  int? _currentSongIndex;
  bool _isPlaying = false;
  bool _isShuffleEnabled = false;
  RepeatModeOption _repeatMode = RepeatModeOption.all;
  double _playbackSpeed = 1.0;

  Duration _currentDuration = Duration.zero;
  Duration _totalDuration = Duration.zero;

  // Temporizador de apagado (Sleep Timer)
  Timer? _sleepTimer;
  Duration? _sleepTimerRemaining;
  Timer? _fadeTimer;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  PlaylistProvider() {
    _setupMediaChannelHandler();
    _initProvider();
  }

  Future<void> _initProvider() async {
    await _loadSavedPreferences();
    await _initAudioSession();
    _listenToPlayerStreams();
    await loadPlaylist();
  }

  // --- GETTERS ---
  /// Todas las canciones de la biblioteca
  List<SongModel> get playlist => _allSongs;

  /// Cola de reproducción activa (Álbum, Artista, Carpeta, Playlist o Biblioteca)
  List<SongModel> get activeQueue =>
      _activeQueue.isNotEmpty ? _activeQueue : _allSongs;
  String get queueTitle => _queueTitle;

  bool get isLoading => _isLoading;
  bool get hasPermission => _hasPermission;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  SongSortOption get sortOption => _sortOption;
  bool get sortAscending => _sortAscending;

  // Getters de Configuración
  bool get useDynamicColors => _useDynamicColors;
  Color get manualAccentColor => _manualAccentColor;
  bool get pureAmoledBlack => _pureAmoledBlack;
  ArtworkShapeOption get artworkShape => _artworkShape;
  bool get showWaveVisualizer => _showWaveVisualizer;
  bool get showAudioBadge => _showAudioBadge;
  bool get showNotificationControls => _showNotificationControls;
  bool get pauseOnHeadphonesUnplugged => _pauseOnHeadphonesUnplugged;
  bool get restartOnPrevious => _restartOnPrevious;
  bool get smoothFadeTransition => _smoothFadeTransition;
  int get minSongDurationSeconds => _minSongDurationSeconds;

  // Getters de Ecualizador
  bool get eqEnabled => _eqEnabled;
  String get eqPresetName => _eqPresetName;
  List<double> get eqBands => List.unmodifiable(_eqBands);
  int get bassBoostStrength => _bassBoostStrength;
  int get virtualizerStrength => _virtualizerStrength;
  double get playerVolume => _playerVolume;

  Color get accentColor {
    if (_useDynamicColors && _currentArtworkPalette != null) {
      return _currentArtworkPalette!.vibrant;
    }
    return _manualAccentColor;
  }

  Color get secondaryColor {
    if (_useDynamicColors && _currentArtworkPalette != null) {
      return _currentArtworkPalette!.muted;
    }
    final hsl = HSLColor.fromColor(_manualAccentColor);
    return hsl
        .withLightness((hsl.lightness * 0.45).clamp(0.15, 0.35))
        .toColor();
  }

  Color get darkArtworkColor {
    if (_pureAmoledBlack) {
      return Colors.black;
    }
    if (_useDynamicColors && _currentArtworkPalette != null) {
      return _currentArtworkPalette!.darkBackground;
    }
    return const Color(0xFF07070B);
  }

  int? get currentSongIndex => _currentSongIndex;
  bool get isPlaying => _isPlaying;
  bool get isShuffleEnabled => _isShuffleEnabled;
  RepeatModeOption get repeatMode => _repeatMode;
  double get playbackSpeed => _playbackSpeed;

  Duration get currentDuration => _currentDuration;
  Duration get totalDuration => _totalDuration;
  Duration? get sleepTimerRemaining => _sleepTimerRemaining;

  Stream<Duration> get positionStream => _audioPlayer.positionStream;

  SongModel? get currentSong {
    final queue = activeQueue;
    if (_currentSongIndex != null &&
        _currentSongIndex! >= 0 &&
        _currentSongIndex! < queue.length) {
      return queue[_currentSongIndex!];
    }
    return null;
  }

  Duration get totalLibraryDuration {
    int totalMs = 0;
    for (final s in _allSongs) {
      totalMs += (s.duration ?? 0);
    }
    return Duration(milliseconds: totalMs);
  }

  List<SongModel> get filteredSongs {
    if (_searchQuery.trim().isEmpty) return _allSongs;
    final q = _searchQuery.toLowerCase();
    return _allSongs.where((song) {
      final title = song.title.toLowerCase();
      final artist = (song.artist ?? '').toLowerCase();
      final album = (song.album ?? '').toLowerCase();
      return title.contains(q) || artist.contains(q) || album.contains(q);
    }).toList();
  }

  List<SongModel> get favoriteSongs =>
      _allSongs.where((song) => _favoriteIds.contains(song.id)).toList();

  List<SongModel> get recentlyPlayedSongs {
    final List<SongModel> result = [];
    for (final id in _recentlyPlayedIds) {
      final idx = _allSongs.indexWhere((s) => s.id == id);
      if (idx != -1) {
        result.add(_allSongs[idx]);
      }
    }
    return result;
  }

  List<SongModel> get recentlyAddedSongs {
    final copy = List<SongModel>.from(_allSongs);
    copy.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
    return copy.take(15).toList();
  }

  /// Ranking de canciones más escuchadas por el usuario
  List<SongModel> get mostPlayedSongs {
    final played = _allSongs
        .where((s) => (_playCounts[s.id] ?? 0) > 0)
        .toList();
    played.sort(
      (a, b) => (_playCounts[b.id] ?? 0).compareTo(_playCounts[a.id] ?? 0),
    );
    return played.take(12).toList();
  }

  int getPlayCount(int songId) => _playCounts[songId] ?? 0;

  Map<String, List<SongModel>> get albumsMap {
    final Map<String, List<SongModel>> map = {};
    for (final song in _allSongs) {
      final albumName = (song.album == null || song.album!.trim().isEmpty)
          ? 'Álbum desconocido'
          : song.album!;
      map.putIfAbsent(albumName, () => []).add(song);
    }
    return map;
  }

  Map<String, List<SongModel>> get artistsMap {
    final Map<String, List<SongModel>> map = {};
    for (final song in _allSongs) {
      final artistName =
          (song.artist == null ||
              song.artist!.trim().isEmpty ||
              song.artist == '<unknown>')
          ? 'Artista desconocido'
          : song.artist!;
      map.putIfAbsent(artistName, () => []).add(song);
    }
    return map;
  }

  /// Agrupación por Carpetas del dispositivo (Estilo BlackPlayer / Stellio)
  Map<String, List<SongModel>> get foldersMap {
    final Map<String, List<SongModel>> map = {};
    for (final song in _allSongs) {
      final path = song.data.replaceAll('\\', '/');
      final lastSlash = path.lastIndexOf('/');
      final folderPath = lastSlash > 0
          ? path.substring(0, lastSlash)
          : 'Memoria interna';
      map.putIfAbsent(folderPath, () => []).add(song);
    }
    return map;
  }

  // --- PLAYLISTS PERSONALIZADAS ---
  Map<String, List<SongModel>> get customPlaylistsMap {
    final Map<String, List<SongModel>> result = {};
    _customPlaylists.forEach((name, ids) {
      final List<SongModel> songs = [];
      for (final id in ids) {
        final idx = _allSongs.indexWhere((s) => s.id == id);
        if (idx != -1) {
          songs.add(_allSongs[idx]);
        }
      }
      result[name] = songs;
    });
    return result;
  }

  List<String> get customPlaylistNames => _customPlaylists.keys.toList();

  void createPlaylist(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    _customPlaylists.putIfAbsent(clean, () => []);
    _savePreferences();
    notifyListeners();
  }

  void deletePlaylist(String name) {
    _customPlaylists.remove(name);
    _savePreferences();
    notifyListeners();
  }

  void addSongToPlaylist(String playlistName, int songId) {
    final list = _customPlaylists.putIfAbsent(playlistName, () => []);
    if (!list.contains(songId)) {
      list.add(songId);
      _savePreferences();
      notifyListeners();
    }
  }

  void removeSongFromPlaylist(String playlistName, int songId) {
    final list = _customPlaylists[playlistName];
    if (list != null) {
      list.remove(songId);
      _savePreferences();
      notifyListeners();
    }
  }

  // --- LETRAS SINCRONIZADAS (.LRC) Y LETRAS PERSONALIZADAS ---
  String? getRawLyricsForSong(SongModel song) {
    if (_customLyrics.containsKey(song.id) &&
        _customLyrics[song.id]!.trim().isNotEmpty) {
      return _customLyrics[song.id];
    }

    // Buscar archivo .lrc o .txt en la misma carpeta del archivo de audio
    try {
      final path = song.data;
      final dotIndex = path.lastIndexOf('.');
      if (dotIndex > 0) {
        final basePath = path.substring(0, dotIndex);
        final lrcFile = File('$basePath.lrc');
        if (lrcFile.existsSync()) {
          final content = lrcFile.readAsStringSync();
          if (content.trim().isNotEmpty) return content;
        }
        final txtFile = File('$basePath.txt');
        if (txtFile.existsSync()) {
          final content = txtFile.readAsStringSync();
          if (content.trim().isNotEmpty) return content;
        }
      }
    } catch (_) {}
    return null;
  }

  List<LyricLine> getParsedLyricsForSong(SongModel song) {
    final raw = getRawLyricsForSong(song);
    if (raw == null || raw.trim().isEmpty) return [];

    final lines = raw.split(RegExp(r'\r?\n'));
    final RegExp timeReg = RegExp(r'\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]');
    final List<LyricLine> parsed = [];

    for (final line in lines) {
      final matches = timeReg.allMatches(line);
      if (matches.isNotEmpty) {
        final text = line.replaceAll(timeReg, '').trim();
        if (text.isEmpty) continue;
        for (final m in matches) {
          final min = int.tryParse(m.group(1) ?? '0') ?? 0;
          final sec = int.tryParse(m.group(2) ?? '0') ?? 0;
          final msStr = (m.group(3) ?? '0').padRight(3, '0');
          final ms = int.tryParse(msStr.substring(0, 3)) ?? 0;
          parsed.add(
            LyricLine(
              timestamp: Duration(minutes: min, seconds: sec, milliseconds: ms),
              text: text,
            ),
          );
        }
      } else if (line.trim().isNotEmpty && !line.startsWith('[')) {
        parsed.add(LyricLine(timestamp: Duration.zero, text: line.trim()));
      }
    }

    parsed.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return parsed;
  }

  void saveCustomLyrics(int songId, String lyricsText) {
    if (lyricsText.trim().isEmpty) {
      _customLyrics.remove(songId);
    } else {
      _customLyrics[songId] = lyricsText.trim();
    }
    _savePreferences();
    notifyListeners();
  }

  // --- ECUALIZADOR Y EFECTOS DE AUDIO NATIVOS ---
  Future<void> _syncAudioEffects() async {
    try {
      final sessionId = _audioPlayer.androidAudioSessionId ?? 0;
      await _mediaChannel.invokeMethod('applyAudioEffects', {
        'sessionId': sessionId,
        'enabled': _eqEnabled,
        'bands': _eqBands,
        'bassBoost': _bassBoostStrength,
        'virtualizer': _virtualizerStrength,
      });
    } catch (e) {
      debugPrint('Error aplicando efectos de audio: $e');
    }
  }

  void setEqEnabled(bool enabled) {
    _eqEnabled = enabled;
    _savePreferences();
    _syncAudioEffects();
    notifyListeners();
  }

  void setEqPreset(String presetName) {
    final preset = eqPresets[presetName];
    if (preset != null) {
      _eqPresetName = presetName;
      _eqBands = List<double>.from(preset);
      _eqEnabled = true;
      _savePreferences();
      _syncAudioEffects();
      notifyListeners();
    }
  }

  void setEqBandGain(int bandIndex, double value) {
    if (bandIndex < 0 || bandIndex >= _eqBands.length) return;
    _eqBands[bandIndex] = value.clamp(-1.0, 1.0);
    _eqPresetName = 'Personalizado';
    _eqEnabled = true;
    _savePreferences();
    _syncAudioEffects();
    notifyListeners();
  }

  void setBassBoostStrength(int strength) {
    _bassBoostStrength = strength.clamp(0, 1000);
    _eqEnabled = true;
    _savePreferences();
    _syncAudioEffects();
    notifyListeners();
  }

  void setVirtualizerStrength(int strength) {
    _virtualizerStrength = strength.clamp(0, 1000);
    _eqEnabled = true;
    _savePreferences();
    _syncAudioEffects();
    notifyListeners();
  }

  Future<void> setPlayerVolume(double vol) async {
    _playerVolume = vol.clamp(0.1, 1.0);
    await _audioPlayer.setVolume(_playerVolume);
    _savePreferences();
    notifyListeners();
  }

  // --- COMUNICACIÓN CON NOTIFICACIÓN NATIVA Y PANTALLA DE BLOQUEO ---
  void _setupMediaChannelHandler() {
    _mediaChannel.setMethodCallHandler((call) async {
      if (call.method == 'onMediaAction') {
        final map = call.arguments as Map<dynamic, dynamic>?;
        final action = map?['action'] as String?;
        switch (action) {
          case 'play':
            await play();
          case 'pause':
            await pause();
          case 'togglePlayPause':
            await togglePlayPause();
          case 'next':
            await playNextSong();
          case 'previous':
            await playPreviousSong();
          case 'seek':
            final posMs = map?['positionMs'] as int?;
            if (posMs != null) {
              await seek(Duration(milliseconds: posMs));
            }
        }
      }
    });
  }

  Future<void> _syncMediaNotification({
    bool includeArtworkBytes = false,
  }) async {
    if (!_showNotificationControls) {
      try {
        await _mediaChannel.invokeMethod('stopNotification');
      } catch (_) {}
      return;
    }

    final song = currentSong;
    if (song == null) return;

    Uint8List? artBytes;
    if (includeArtworkBytes) {
      artBytes = _artworkBytesCache[song.id];
      if (artBytes == null) {
        try {
          artBytes = await _audioQuery.queryArtwork(
            song.id,
            ArtworkType.AUDIO,
            size: 320,
            quality: 85,
          );
          if (artBytes != null && artBytes.isNotEmpty) {
            _artworkBytesCache[song.id] = artBytes;
          }
        } catch (_) {}
      }
    }

    try {
      await _mediaChannel.invokeMethod('updateNotification', {
        'title': song.title,
        'artist': song.artist ?? 'Artista desconocido',
        'album': song.album ?? 'Wavvy Player',
        'isPlaying': _isPlaying,
        'positionMs': _currentDuration.inMilliseconds,
        'durationMs': _totalDuration.inMilliseconds > 0
            ? _totalDuration.inMilliseconds
            : (song.duration ?? 0),
        'speed': _playbackSpeed,
        'artBytes': artBytes,
      });
    } catch (e) {
      debugPrint('Error al actualizar notificación multimedia: $e');
    }
  }

  // --- PERSISTENCIA DE CONFIGURACIÓN, PLAYLISTS, LETRAS Y ESTADÍSTICAS ---
  Future<void> _loadSavedPreferences() async {
    try {
      final raw = await _mediaChannel.invokeMethod<Map<dynamic, dynamic>>(
        'loadPrefs',
      );
      if (raw == null) return;

      _useDynamicColors =
          (raw['useDynamicColors'] as bool?) ?? _useDynamicColors;
      final savedColor = raw['manualAccentColor'] as int?;
      if (savedColor != null) {
        _manualAccentColor = Color(savedColor);
      }
      _pureAmoledBlack = (raw['pureAmoledBlack'] as bool?) ?? _pureAmoledBlack;

      final shapeIdx = raw['artworkShape'] as int?;
      if (shapeIdx != null &&
          shapeIdx >= 0 &&
          shapeIdx < ArtworkShapeOption.values.length) {
        _artworkShape = ArtworkShapeOption.values[shapeIdx];
      }

      _showWaveVisualizer =
          (raw['showWaveVisualizer'] as bool?) ?? _showWaveVisualizer;
      _showAudioBadge = (raw['showAudioBadge'] as bool?) ?? _showAudioBadge;
      _showNotificationControls =
          (raw['showNotificationControls'] as bool?) ??
          _showNotificationControls;
      _pauseOnHeadphonesUnplugged =
          (raw['pauseOnHeadphonesUnplugged'] as bool?) ??
          _pauseOnHeadphonesUnplugged;
      _restartOnPrevious =
          (raw['restartOnPrevious'] as bool?) ?? _restartOnPrevious;
      _smoothFadeTransition =
          (raw['smoothFadeTransition'] as bool?) ?? _smoothFadeTransition;
      _minSongDurationSeconds =
          (raw['minSongDurationSeconds'] as int?) ?? _minSongDurationSeconds;

      // Ecualizador
      _eqEnabled = (raw['eqEnabled'] as bool?) ?? _eqEnabled;
      _eqPresetName = (raw['eqPresetName'] as String?) ?? _eqPresetName;
      _bassBoostStrength =
          (raw['bassBoostStrength'] as int?) ?? _bassBoostStrength;
      _virtualizerStrength =
          (raw['virtualizerStrength'] as int?) ?? _virtualizerStrength;
      final eqBandsStr = raw['eqBands'] as String?;
      if (eqBandsStr != null && eqBandsStr.isNotEmpty) {
        final parts = eqBandsStr.split(',');
        if (parts.length == 5) {
          _eqBands = parts.map((p) => double.tryParse(p) ?? 0.0).toList();
        }
      }

      // Última canción reproducida
      _savedLastSongId = raw['lastSongId'] as int?;
      _savedLastPositionMs = (raw['lastPositionMs'] as int?) ?? 0;

      // Favoritos e historial
      final favStr = raw['favoriteIds'] as String?;
      if (favStr != null && favStr.isNotEmpty) {
        _favoriteIds.clear();
        for (final part in favStr.split(',')) {
          final parsed = int.tryParse(part);
          if (parsed != null) _favoriteIds.add(parsed);
        }
      }

      final recentStr = raw['recentlyPlayedIds'] as String?;
      if (recentStr != null && recentStr.isNotEmpty) {
        _recentlyPlayedIds.clear();
        for (final part in recentStr.split(',')) {
          final parsed = int.tryParse(part);
          if (parsed != null) _recentlyPlayedIds.add(parsed);
        }
      }

      // Estadísticas de reproducción (JSON)
      final playCountsJson = raw['playCountsJson'] as String?;
      if (playCountsJson != null && playCountsJson.isNotEmpty) {
        final decoded = jsonDecode(playCountsJson) as Map<String, dynamic>;
        _playCounts.clear();
        decoded.forEach((k, v) {
          final id = int.tryParse(k);
          if (id != null && v is int) {
            _playCounts[id] = v;
          }
        });
      }

      // Playlists personalizadas (JSON)
      final playlistsJson = raw['customPlaylistsJson'] as String?;
      if (playlistsJson != null && playlistsJson.isNotEmpty) {
        final decoded = jsonDecode(playlistsJson) as Map<String, dynamic>;
        _customPlaylists.clear();
        decoded.forEach((k, v) {
          if (v is List) {
            _customPlaylists[k] = v.whereType<int>().toList();
          }
        });
      }

      // Letras personalizadas (JSON)
      final lyricsJson = raw['customLyricsJson'] as String?;
      if (lyricsJson != null && lyricsJson.isNotEmpty) {
        final decoded = jsonDecode(lyricsJson) as Map<String, dynamic>;
        _customLyrics.clear();
        decoded.forEach((k, v) {
          final id = int.tryParse(k);
          if (id != null && v is String) {
            _customLyrics[id] = v;
          }
        });
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error cargando preferencias: $e');
    }
  }

  Future<void> _savePreferences() async {
    try {
      final playCountsStr = jsonEncode(
        _playCounts.map((k, v) => MapEntry(k.toString(), v)),
      );
      final playlistsStr = jsonEncode(_customPlaylists);
      final lyricsStr = jsonEncode(
        _customLyrics.map((k, v) => MapEntry(k.toString(), v)),
      );

      await _mediaChannel.invokeMethod('savePrefs', {
        'useDynamicColors': _useDynamicColors,
        'manualAccentColor': _manualAccentColor.toARGB32(),
        'pureAmoledBlack': _pureAmoledBlack,
        'artworkShape': _artworkShape.index,
        'showWaveVisualizer': _showWaveVisualizer,
        'showAudioBadge': _showAudioBadge,
        'showNotificationControls': _showNotificationControls,
        'pauseOnHeadphonesUnplugged': _pauseOnHeadphonesUnplugged,
        'restartOnPrevious': _restartOnPrevious,
        'smoothFadeTransition': _smoothFadeTransition,
        'minSongDurationSeconds': _minSongDurationSeconds,
        'eqEnabled': _eqEnabled,
        'eqPresetName': _eqPresetName,
        'eqBands': _eqBands.map((e) => e.toStringAsFixed(2)).join(','),
        'bassBoostStrength': _bassBoostStrength,
        'virtualizerStrength': _virtualizerStrength,
        'lastSongId': currentSong?.id ?? _savedLastSongId ?? -1,
        'lastPositionMs': _currentDuration.inMilliseconds,
        'favoriteIds': _favoriteIds.join(','),
        'recentlyPlayedIds': _recentlyPlayedIds.join(','),
        'playCountsJson': playCountsStr,
        'customPlaylistsJson': playlistsStr,
        'customLyricsJson': lyricsStr,
      });
    } catch (e) {
      debugPrint('Error guardando preferencias: $e');
    }
  }

  // --- SETTERS DE CONFIGURACIÓN ---
  void setAccentColor(Color color) {
    _manualAccentColor = color;
    _useDynamicColors = false;
    _savePreferences();
    notifyListeners();
  }

  void setUseDynamicColors(bool value) {
    _useDynamicColors = value;
    _savePreferences();
    if (value && currentSong != null) {
      _updatePaletteForSong(currentSong!);
    } else {
      notifyListeners();
    }
  }

  void setPureAmoledBlack(bool value) {
    _pureAmoledBlack = value;
    _savePreferences();
    notifyListeners();
  }

  void setArtworkShape(ArtworkShapeOption shape) {
    _artworkShape = shape;
    _savePreferences();
    notifyListeners();
  }

  void setShowWaveVisualizer(bool value) {
    _showWaveVisualizer = value;
    _savePreferences();
    notifyListeners();
  }

  void setShowAudioBadge(bool value) {
    _showAudioBadge = value;
    _savePreferences();
    notifyListeners();
  }

  void setShowNotificationControls(bool value) {
    _showNotificationControls = value;
    _savePreferences();
    _syncMediaNotification(includeArtworkBytes: true);
    notifyListeners();
  }

  void setPauseOnHeadphonesUnplugged(bool value) {
    _pauseOnHeadphonesUnplugged = value;
    _savePreferences();
    notifyListeners();
  }

  void setRestartOnPrevious(bool value) {
    _restartOnPrevious = value;
    _savePreferences();
    notifyListeners();
  }

  void setSmoothFadeTransition(bool value) {
    _smoothFadeTransition = value;
    _savePreferences();
    notifyListeners();
  }

  Future<void> setMinSongDurationSeconds(int seconds) async {
    _minSongDurationSeconds = seconds;
    await _savePreferences();
    await loadPlaylist();
  }

  void clearRecentlyPlayed() {
    _recentlyPlayedIds.clear();
    _playCounts.clear();
    _savePreferences();
    notifyListeners();
  }

  void clearFavorites() {
    _favoriteIds.clear();
    _savePreferences();
    notifyListeners();
  }

  // --- EXTRACCIÓN DINÁMICA DE COLORES DE LA CARÁTULA ---
  Future<void> _updatePaletteForSong(SongModel song) async {
    if (_paletteCache.containsKey(song.id)) {
      _currentArtworkPalette = _paletteCache[song.id];
      notifyListeners();
      return;
    }

    try {
      Uint8List? bytes = _artworkBytesCache[song.id];
      bytes ??= await _audioQuery.queryArtwork(
        song.id,
        ArtworkType.AUDIO,
        size: 300,
        quality: 85,
      );

      if (bytes != null && bytes.isNotEmpty) {
        _artworkBytesCache[song.id] = bytes;
        final palette = await _extractPaletteFromBytes(bytes, song.id);
        _paletteCache[song.id] = palette;
        if (currentSong?.id == song.id) {
          _currentArtworkPalette = palette;
          notifyListeners();
        }
        return;
      }
    } catch (e) {
      debugPrint('No se pudo extraer color de carátula: $e');
    }

    final fallback = _fallbackPaletteForId(song.id);
    _paletteCache[song.id] = fallback;
    if (currentSong?.id == song.id) {
      _currentArtworkPalette = fallback;
      notifyListeners();
    }
  }

  Future<ArtworkPalette> _extractPaletteFromBytes(
    Uint8List bytes,
    int fallbackSeed,
  ) async {
    try {
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 20,
        targetHeight: 20,
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      image.dispose();

      if (byteData == null) {
        return _fallbackPaletteForId(fallbackSeed);
      }

      final data = byteData.buffer.asUint8List();
      final List<double> bucketWeights = List.filled(12, 0.0);
      final List<double> bucketR = List.filled(12, 0.0);
      final List<double> bucketG = List.filled(12, 0.0);
      final List<double> bucketB = List.filled(12, 0.0);

      for (int i = 0; i < data.length; i += 4) {
        final r = data[i];
        final g = data[i + 1];
        final b = data[i + 2];
        final a = data[i + 3];
        if (a < 128) continue;

        final color = Color.fromARGB(255, r, g, b);
        final hsl = HSLColor.fromColor(color);

        if (hsl.lightness < 0.12 || hsl.lightness > 0.90) continue;
        if (hsl.saturation < 0.15) continue;

        final weight = hsl.saturation * (1.0 - (hsl.lightness - 0.5).abs());
        final bucket = (hsl.hue / 30.0).floor() % 12;

        bucketWeights[bucket] += weight;
        bucketR[bucket] += r * weight;
        bucketG[bucket] += g * weight;
        bucketB[bucket] += b * weight;
      }

      int bestBucket = -1;
      double maxWeight = 0.0;
      for (int b = 0; b < 12; b++) {
        if (bucketWeights[b] > maxWeight) {
          maxWeight = bucketWeights[b];
          bestBucket = b;
        }
      }

      if (bestBucket == -1 || maxWeight <= 0) {
        return _fallbackPaletteForId(fallbackSeed);
      }

      final avgR = (bucketR[bestBucket] / maxWeight).round().clamp(0, 255);
      final avgG = (bucketG[bestBucket] / maxWeight).round().clamp(0, 255);
      final avgB = (bucketB[bestBucket] / maxWeight).round().clamp(0, 255);

      final baseHsl = HSLColor.fromColor(Color.fromARGB(255, avgR, avgG, avgB));

      final vibrant = baseHsl
          .withSaturation(baseHsl.saturation.clamp(0.62, 0.95))
          .withLightness(baseHsl.lightness.clamp(0.56, 0.68))
          .toColor();

      final muted = baseHsl
          .withHue((baseHsl.hue + 18) % 360)
          .withSaturation(baseHsl.saturation.clamp(0.40, 0.75))
          .withLightness(0.28)
          .toColor();

      final darkBg = baseHsl
          .withSaturation(baseHsl.saturation.clamp(0.30, 0.55))
          .withLightness(0.08)
          .toColor();

      return ArtworkPalette(
        vibrant: vibrant,
        muted: muted,
        darkBackground: darkBg,
      );
    } catch (_) {
      return _fallbackPaletteForId(fallbackSeed);
    }
  }

  ArtworkPalette _fallbackPaletteForId(int id) {
    final hues = [265.0, 190.0, 340.0, 155.0, 35.0, 215.0];
    final hue = hues[id.abs() % hues.length];
    final base = HSLColor.fromAHSL(1.0, hue, 0.78, 0.60);
    return ArtworkPalette(
      vibrant: base.toColor(),
      muted: base.withLightness(0.26).toColor(),
      darkBackground: base.withSaturation(0.40).withLightness(0.07).toColor(),
    );
  }

  // --- CONFIGURACIÓN DE AUDIO SESSION ---
  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      _subscriptions.add(
        session.becomingNoisyEventStream.listen((_) {
          if (_pauseOnHeadphonesUnplugged) {
            pause();
          }
        }),
      );
    } catch (e) {
      debugPrint('Error al configurar AudioSession: $e');
    }
  }

  // --- CARGA DE MÚSICA Y RESTAURACIÓN DE LA ÚLTIMA CANCIÓN ---
  Future<void> loadPlaylist() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      bool granted = await _audioQuery.checkAndRequest(retryRequest: true);

      if (!granted) {
        final audioStatus = await Permission.audio.request();
        final storageStatus = await Permission.storage.request();
        granted = audioStatus.isGranted || storageStatus.isGranted;
      }

      unawaited(Permission.notification.request());

      _hasPermission = granted;

      if (!granted) {
        _isLoading = false;
        _errorMessage =
            'Permiso de almacenamiento/audio denegado. Concédelo para escanear tu música.';
        notifyListeners();
        return;
      }

      final songs = await _audioQuery.querySongs(
        sortType: _mapSortType(_sortOption),
        orderType: _sortAscending
            ? OrderType.ASC_OR_SMALLER
            : OrderType.DESC_OR_GREATER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      final minDurationMs = _minSongDurationSeconds * 1000;
      _allSongs = songs
          .where(
            (s) =>
                (s.duration ?? (minDurationMs + 1000)) >= minDurationMs &&
                s.isMusic != false,
          )
          .toList();

      if (_allSongs.isEmpty && songs.isNotEmpty) {
        _allSongs = songs;
      }

      if (_activeQueue.isEmpty) {
        _activeQueue = List<SongModel>.from(_allSongs);
        _queueTitle = 'Todas las pistas';
      }

      _isLoading = false;
      notifyListeners();

      // Restaurar la última canción y posición guardada al iniciar la app
      if (!_restoredInitialSong &&
          _currentSongIndex == null &&
          _savedLastSongId != null &&
          _savedLastSongId! >= 0) {
        _restoredInitialSong = true;
        final lastIdx = _activeQueue.indexWhere(
          (s) => s.id == _savedLastSongId,
        );
        if (lastIdx != -1) {
          await setCurrentSongIndex(
            lastIdx,
            autoPlay: false,
            initialSeek: Duration(milliseconds: _savedLastPositionMs),
          );
        }
      }
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Error al escanear la biblioteca musical: $e';
      notifyListeners();
    }
  }

  SongSortType _mapSortType(SongSortOption option) {
    switch (option) {
      case SongSortOption.title:
        return SongSortType.TITLE;
      case SongSortOption.artist:
        return SongSortType.ARTIST;
      case SongSortOption.album:
        return SongSortType.ALBUM;
      case SongSortOption.dateAdded:
        return SongSortType.DATE_ADDED;
      case SongSortOption.duration:
        return SongSortType.DURATION;
    }
  }

  // --- BÚSQUEDA Y ORDEN ---
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setSortOption(SongSortOption option, {bool? ascending}) {
    final currentSongId = currentSong?.id;
    _sortOption = option;
    if (ascending != null) {
      _sortAscending = ascending;
    }

    _allSongs.sort((a, b) {
      int cmp;
      switch (_sortOption) {
        case SongSortOption.title:
          cmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case SongSortOption.artist:
          cmp = (a.artist ?? '').toLowerCase().compareTo(
            (b.artist ?? '').toLowerCase(),
          );
        case SongSortOption.album:
          cmp = (a.album ?? '').toLowerCase().compareTo(
            (b.album ?? '').toLowerCase(),
          );
        case SongSortOption.dateAdded:
          cmp = (a.dateAdded ?? 0).compareTo(b.dateAdded ?? 0);
        case SongSortOption.duration:
          cmp = (a.duration ?? 0).compareTo(b.duration ?? 0);
      }
      return _sortAscending ? cmp : -cmp;
    });

    if (_queueTitle == 'Todas las pistas') {
      _activeQueue = List<SongModel>.from(_allSongs);
      if (currentSongId != null) {
        final newIdx = _activeQueue.indexWhere((s) => s.id == currentSongId);
        _currentSongIndex = newIdx != -1 ? newIdx : null;
      }
    }
    notifyListeners();
  }

  // --- FAVORITOS ---
  bool isFavorite(int songId) => _favoriteIds.contains(songId);

  void toggleFavorite(int songId) {
    if (_favoriteIds.contains(songId)) {
      _favoriteIds.remove(songId);
    } else {
      _favoriteIds.add(songId);
    }
    _savePreferences();
    notifyListeners();
  }

  // --- CONTROLES DE REPRODUCCIÓN Y COLA CONTEXTUAL ---
  void _startVolumeFadeIn() {
    _fadeTimer?.cancel();
    if (!_smoothFadeTransition) {
      _audioPlayer.setVolume(_playerVolume);
      return;
    }
    double step = 0.15;
    _audioPlayer.setVolume(step * _playerVolume);
    _fadeTimer = Timer.periodic(const Duration(milliseconds: 65), (timer) {
      step += 0.17;
      if (step >= 1.0) {
        _audioPlayer.setVolume(_playerVolume);
        timer.cancel();
      } else {
        _audioPlayer.setVolume((step * _playerVolume).clamp(0.0, 1.0));
      }
    });
  }

  Future<void> play() async {
    try {
      _isPlaying = true;
      notifyListeners();
      _startVolumeFadeIn();
      unawaited(_syncMediaNotification());
      await _audioPlayer.play();
      unawaited(_syncAudioEffects());
    } catch (e) {
      debugPrint('Error al reproducir: $e');
    }
  }

  Future<void> pause() async {
    try {
      _fadeTimer?.cancel();
      _isPlaying = false;
      notifyListeners();
      unawaited(_savePreferences());
      unawaited(_syncMediaNotification());
      await _audioPlayer.pause();
    } catch (e) {
      debugPrint('Error al pausar: $e');
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      if (_currentSongIndex == null && activeQueue.isNotEmpty) {
        await setCurrentSongIndex(0);
      } else {
        await play();
      }
    }
  }

  /// Reproduce una canción dentro de un contexto específico (Álbum, Artista, Carpeta, Favoritos, Playlist o Biblioteca)
  Future<void> playSong(
    SongModel song, {
    List<SongModel>? contextQueue,
    String? contextTitle,
  }) async {
    if (contextQueue != null && contextQueue.isNotEmpty) {
      _activeQueue = List<SongModel>.from(contextQueue);
      _queueTitle = contextTitle ?? 'Cola personalizada';
    } else if (_activeQueue.isEmpty || _queueTitle != 'Todas las pistas') {
      _activeQueue = List<SongModel>.from(_allSongs);
      _queueTitle = 'Todas las pistas';
    }

    final index = _activeQueue.indexWhere((s) => s.id == song.id);
    if (index != -1) {
      await setCurrentSongIndex(index);
    }
  }

  /// Inserta una pista inmediatamente después de la canción actual ("Reproducir a continuación")
  void playNextInQueue(SongModel song) {
    if (_activeQueue.isEmpty) {
      _activeQueue = List<SongModel>.from(_allSongs);
    }
    final insertIndex = (_currentSongIndex != null)
        ? (_currentSongIndex! + 1).clamp(0, _activeQueue.length)
        : 0;
    _activeQueue.insert(insertIndex, song);
    notifyListeners();
  }

  /// Agrega una pista al final de la cola actual
  void addToQueue(SongModel song) {
    if (_activeQueue.isEmpty) {
      _activeQueue = List<SongModel>.from(_allSongs);
    }
    _activeQueue.add(song);
    notifyListeners();
  }

  /// Reordena la cola de reproducción mediante Drag & Drop
  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _activeQueue.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= _activeQueue.length) return;

    final currentId = currentSong?.id;
    final item = _activeQueue.removeAt(oldIndex);
    _activeQueue.insert(newIndex, item);

    if (currentId != null) {
      _currentSongIndex = _activeQueue.indexWhere((s) => s.id == currentId);
    }
    notifyListeners();
  }

  Future<void> setCurrentSongIndex(
    int index, {
    bool autoPlay = true,
    Duration? initialSeek,
  }) async {
    final queue = activeQueue;
    if (index < 0 || index >= queue.length) return;

    _currentSongIndex = index;
    _currentDuration = initialSeek ?? Duration.zero;
    final song = queue[index];

    if (autoPlay) {
      _recentlyPlayedIds.remove(song.id);
      _recentlyPlayedIds.insert(0, song.id);
      if (_recentlyPlayedIds.length > 20) {
        _recentlyPlayedIds.removeLast();
      }
      _playCounts[song.id] = (_playCounts[song.id] ?? 0) + 1;
      unawaited(_savePreferences());
    }

    notifyListeners();

    unawaited(_updatePaletteForSong(song));

    if (song.uri == null) {
      _errorMessage = 'La pista "${song.title}" no tiene una ruta URI válida.';
      notifyListeners();
      return;
    }

    try {
      final duration = await _audioPlayer.setAudioSource(
        AudioSource.uri(Uri.parse(song.uri!)),
        initialPosition: initialSeek,
      );
      if (duration != null) {
        _totalDuration = duration;
      }
      await _audioPlayer.setSpeed(_playbackSpeed);

      if (autoPlay) {
        _isPlaying = true;
        notifyListeners();
        _startVolumeFadeIn();
        unawaited(_syncMediaNotification(includeArtworkBytes: true));
        await _audioPlayer.play();
        unawaited(_syncAudioEffects());
      } else {
        _isPlaying = false;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error al cargar canción: $e');
      _isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> shuffleAll({List<SongModel>? customList, String? title}) async {
    if (customList != null && customList.isNotEmpty) {
      _activeQueue = List<SongModel>.from(customList);
      _queueTitle = title ?? 'Mezcla personalizada';
    } else {
      _activeQueue = List<SongModel>.from(_allSongs);
      _queueTitle = 'Todas las pistas';
    }
    if (_activeQueue.isEmpty) return;

    _isShuffleEnabled = true;
    final randomIndex = _random.nextInt(_activeQueue.length);
    await setCurrentSongIndex(randomIndex);
  }

  Future<void> playNextSong() async {
    final queue = activeQueue;
    if (queue.isEmpty || _currentSongIndex == null) return;

    if (_isShuffleEnabled && queue.length > 1) {
      int nextIndex = _currentSongIndex!;
      while (nextIndex == _currentSongIndex) {
        nextIndex = _random.nextInt(queue.length);
      }
      await setCurrentSongIndex(nextIndex);
      return;
    }

    if (_currentSongIndex! < queue.length - 1) {
      await setCurrentSongIndex(_currentSongIndex! + 1);
    } else if (_repeatMode == RepeatModeOption.all) {
      await setCurrentSongIndex(0);
    } else {
      await pause();
      await seek(Duration.zero);
    }
  }

  Future<void> playPreviousSong() async {
    final queue = activeQueue;
    if (queue.isEmpty || _currentSongIndex == null) return;

    if (_restartOnPrevious && _currentDuration.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    if (_currentSongIndex! > 0) {
      await setCurrentSongIndex(_currentSongIndex! - 1);
    } else {
      await setCurrentSongIndex(queue.length - 1);
    }
  }

  void toggleShuffle() {
    _isShuffleEnabled = !_isShuffleEnabled;
    notifyListeners();
  }

  void cycleRepeatMode() {
    switch (_repeatMode) {
      case RepeatModeOption.off:
        _repeatMode = RepeatModeOption.all;
      case RepeatModeOption.all:
        _repeatMode = RepeatModeOption.one;
      case RepeatModeOption.one:
        _repeatMode = RepeatModeOption.off;
    }
    notifyListeners();
  }

  Future<void> setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed.clamp(0.5, 2.0);
    await _audioPlayer.setSpeed(_playbackSpeed);
    unawaited(_syncMediaNotification());
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    _currentDuration = position;
    await _audioPlayer.seek(position);
    unawaited(_savePreferences());
    unawaited(_syncMediaNotification());
  }

  // --- TEMPORIZADOR DE SUEÑO ---
  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    if (duration == null) {
      _sleepTimerRemaining = null;
      notifyListeners();
      return;
    }

    _sleepTimerRemaining = duration;
    notifyListeners();

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sleepTimerRemaining == null ||
          _sleepTimerRemaining!.inSeconds <= 1) {
        timer.cancel();
        _sleepTimerRemaining = null;
        pause();
        notifyListeners();
      } else {
        _sleepTimerRemaining =
            _sleepTimerRemaining! - const Duration(seconds: 1);
        if (_sleepTimerRemaining!.inSeconds % 60 == 0 ||
            _sleepTimerRemaining!.inSeconds <= 10) {
          notifyListeners();
        }
      }
    });
  }

  // --- LISTENERS DE STREAMS ---
  void _listenToPlayerStreams() {
    _subscriptions.add(
      _audioPlayer.durationStream.listen((duration) {
        final newTotal = duration ?? Duration.zero;
        if (_totalDuration != newTotal) {
          _totalDuration = newTotal;
          notifyListeners();
          unawaited(_syncMediaNotification());
        }
      }),
    );

    _subscriptions.add(
      _audioPlayer.positionStream.listen((position) {
        _currentDuration = position;
      }),
    );

    _subscriptions.add(
      _audioPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          _handleSongCompleted();
        }
        if (state.playing != _isPlaying) {
          _isPlaying = state.playing;
          notifyListeners();
          unawaited(_syncMediaNotification());
        }
      }),
    );
  }

  Future<void> _handleSongCompleted() async {
    if (_repeatMode == RepeatModeOption.one && _currentSongIndex != null) {
      await seek(Duration.zero);
      await play();
    } else {
      await playNextSong();
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _fadeTimer?.cancel();
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _audioPlayer.dispose();
    super.dispose();
  }
}
