// lib/player_page.dart

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'providers/playlist_provider.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({Key? key}) : super(key: key);

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Consumer<PlaylistProvider>(
      builder: (context, provider, child) {
        final currentSong = provider.currentSong;
        final isPlaying = provider.isPlaying;
        final currentDuration = provider.currentDuration;
        final totalDuration = provider.totalDuration;

        if (currentSong == null) {
          return Scaffold(
            backgroundColor: Colors.grey.shade900,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Fondo desenfocado
              QueryArtworkWidget(
                id: currentSong.id, // <-- 9. Usamos 'currentSong'
                type: ArtworkType.AUDIO,
                artworkFit: BoxFit.cover,
                nullArtworkWidget: Container(
                  color: Colors.grey.shade800,
                  child: const Icon(
                    Icons.music_note,
                    size: 100,
                    color: Colors.white,
                  ),
                ),
              ),

              // Capa de desenfoque
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                child: Container(color: Colors.black.withOpacity(0.5)),
              ),

              // Contenido
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 32),

                      // Portada grande
                      SizedBox(
                        height: screenWidth * 0.8,
                        width: screenWidth * 0.8,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: QueryArtworkWidget(
                            id: currentSong.id,
                            type: ArtworkType.AUDIO,
                            artworkFit: BoxFit.cover,
                            nullArtworkWidget: Container(
                              color: Colors.grey.shade800,
                              child: const Icon(
                                Icons.music_note,
                                size: 100,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Título
                      Text(
                        currentSong.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currentSong.artist ?? "Artista desconocido",
                        style: TextStyle(color: Colors.grey.shade300),
                      ),
                      const SizedBox(height: 32),

                      // Controles de reproducción
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.skip_previous,
                              color: Colors.white,
                              size: 40,
                            ),

                            onPressed: provider.playPreviousSong,
                          ),
                          IconButton(
                            icon: Icon(
                              isPlaying
                                  ? Icons.pause_circle
                                  : Icons.play_circle,
                              color: Colors.white,
                              size: 64,
                            ),
                            onPressed: () {
                              isPlaying ? provider.pause() : provider.play();
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.skip_next,
                              color: Colors.white,
                              size: 40,
                            ),

                            onPressed: provider.playNextSong,
                          ),
                        ],
                      ),

                      Column(
                        children: [
                          Slider(
                            activeColor: Colors.white,
                            inactiveColor: Colors.grey.shade600,
                            value: currentDuration.inSeconds.toDouble(),
                            max: totalDuration.inSeconds > 0
                                ? totalDuration.inSeconds.toDouble()
                                : 1.0,
                            onChanged: (value) {
                              provider.seek(Duration(seconds: value.toInt()));
                            },
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(currentDuration),
                                style: const TextStyle(color: Colors.white),
                              ),
                              Text(
                                _formatDuration(totalDuration),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }
}
