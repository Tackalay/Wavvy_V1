import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'player_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final AudioPlayer _player = AudioPlayer();

  List<SongModel> _songs = [];

  @override
  void initState() {
    super.initState();
    pedirPermisos();
  }

  Future<void> pedirPermisos() async {
    var permiso = await Permission.audio.request();

    if (permiso.isGranted) {
      var canciones = await _audioQuery.querySongs();
      setState(() {
        _songs = canciones;
      });
    }
  }

  /*void reproducir(SongModel cancion) async {
    await _player.setAudioSource(AudioSource.uri(Uri.parse(cancion.uri!)));
    _player.play();
  }*/

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          "Wavvy Player 🎵",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: _songs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _songs.length,
              itemBuilder: (context, index) {
                final cancion = _songs[index];
                return ListTile(
                  leading: QueryArtworkWidget(
                    id: cancion.id,
                    type: ArtworkType.AUDIO,
                    nullArtworkWidget: const Icon(
                      Icons.music_note,
                      color: Colors.white,
                    ),
                    artworkBorder: BorderRadius.circular(8),
                    artworkHeight: 50,
                    artworkWidth: 50,
                  ),
                  title: Text(
                    cancion.title,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    cancion.artist ?? "Artista desconocido",
                    style: TextStyle(color: Colors.grey.shade400),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        transitionDuration: const Duration(
                          milliseconds: 400,
                        ), // ← agrega esto
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            PlayerPage(
                              cancion: cancion,
                              player: _player,
                            ), // ← AQUÍ el cambio
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              const begin = Offset(
                                0.0,
                                1.0,
                              ); // De abajo hacia arriba
                              const end = Offset.zero;
                              const curve = Curves.ease;

                              final tween = Tween(
                                begin: begin,
                                end: end,
                              ).chain(CurveTween(curve: curve));

                              return SlideTransition(
                                position: animation.drive(tween),
                                child: child,
                              );
                            },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
