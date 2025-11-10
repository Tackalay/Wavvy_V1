// lib/home.dart

import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'providers/playlist_provider.dart';
import 'player_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlaylistProvider>(
      builder: (context, provider, child) {
        final songs = provider.playlist;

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

          body: songs.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    final cancion = songs[index];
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
                        provider.setCurrentSongIndex(index);

                        Navigator.of(context).push(
                          PageRouteBuilder(
                            transitionDuration: const Duration(
                              milliseconds: 400,
                            ),

                            pageBuilder:
                                (context, animation, secondaryAnimation) =>
                                    const PlayerPage(),
                            transitionsBuilder:
                                (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  const begin = Offset(0.0, 1.0);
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
      },
    );
  }
}
