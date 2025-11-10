// lib/providers/playlist_provider.dart

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

class PlaylistProvider extends ChangeNotifier {
  // Usamos las herramientas que ya tienes
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<SongModel> _playlist = [];

  // Estado actual
  int? _currentSongIndex;
  bool _isPlaying = false;
  Duration _currentDuration = Duration.zero;
  Duration _totalDuration = Duration.zero;

  // --- CONSTRUCTOR ---
  PlaylistProvider() {
    loadPlaylist();
    listenToDuration();
  }

  List<SongModel> get playlist => _playlist;
  int? get currentSongIndex => _currentSongIndex;
  bool get isPlaying => _isPlaying;
  Duration get currentDuration => _currentDuration;
  Duration get totalDuration => _totalDuration;

  SongModel? get currentSong =>
      _currentSongIndex != null ? _playlist[_currentSongIndex!] : null;

  // --- CAMBIO: Nueva función para cargar la música ---
  void loadPlaylist() async {
    var permiso = await Permission.audio.request();
    if (permiso.isGranted) {
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        ignoreCase: true,
      );
      _playlist = songs;
      notifyListeners();
    } else {
      print("Permiso de audio denegado");
    }
  }

  // --- FUNCIONES PRINCIPALES ---

  void play() async {
    _isPlaying = true;
    await _audioPlayer.play();
    notifyListeners();
  }

  void pause() async {
    _isPlaying = false;
    await _audioPlayer.pause();
    notifyListeners();
  }

  // Cambiar de canción
  void setCurrentSongIndex(int index) {
    _currentSongIndex = index;
    if (_currentSongIndex != null) {
      final song = _playlist[_currentSongIndex!];
      if (song.uri == null) {
        print("Error: La canción no tiene URI");
        return;
      }

      try {
        _audioPlayer.setAudioSource(AudioSource.uri(Uri.parse(song.uri!)));
        play();
      } catch (e) {
        print("Error al cargar canción: $e");
      }
    }
    notifyListeners();
  }

  // --- LÓGICA DE SIGUIENTE / ANTERIOR ---

  void playNextSong() {
    if (_currentSongIndex != null) {
      if (_currentSongIndex! < _playlist.length - 1) {
        setCurrentSongIndex(_currentSongIndex! + 1);
      } else {
        setCurrentSongIndex(0);
      }
    }
  }

  void playPreviousSong() {
    if (_currentSongIndex != null) {
      if (_currentSongIndex! > 0) {
        setCurrentSongIndex(_currentSongIndex! - 1);
      } else {
        setCurrentSongIndex(_playlist.length - 1);
      }
    }
  }

  // --- MANEJO DEL SLIDER Y DURACIÓN ---

  void listenToDuration() {
    _audioPlayer.durationStream.listen((duration) {
      _totalDuration = duration ?? Duration.zero;
      notifyListeners();
    });

    _audioPlayer.positionStream.listen((position) {
      _currentDuration = position;
      notifyListeners();
    });

    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        playNextSong();
      }
      if (state.playing != _isPlaying) {
        _isPlaying = state.playing;
        notifyListeners();
      }
    });
  }

  void seek(Duration position) {
    _audioPlayer.seek(position);
  }
}
