import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:just_audio/just_audio.dart';

class PlayerPage extends StatefulWidget {
  final SongModel cancion;
  final AudioPlayer player;

  const PlayerPage({Key? key, required this.cancion, required this.player})
    : super(key: key);

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  bool isPlaying = false;

  @override
  void initState() {
    super.initState();

    widget.player
        .setAudioSource(AudioSource.uri(Uri.parse(widget.cancion.uri!)))
        .then((_) => widget.player.play());

    widget.player.playingStream.listen((playing) {
      setState(() {
        isPlaying = playing;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo desenfocado
          QueryArtworkWidget(
            id: widget.cancion.id,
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
                        id: widget.cancion.id,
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
                    widget.cancion.title,
                    style: const TextStyle(color: Colors.white, fontSize: 22),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.cancion.artist ?? "Artista desconocido",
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
                        onPressed: () {},
                      ),
                      IconButton(
                        icon: Icon(
                          isPlaying ? Icons.pause_circle : Icons.play_circle,
                          color: Colors.white,
                          size: 64,
                        ),
                        onPressed: () {
                          isPlaying
                              ? widget.player.pause()
                              : widget.player.play();
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.skip_next,
                          color: Colors.white,
                          size: 40,
                        ),
                        onPressed: () {},
                      ),
                    ],
                  ),

                  // Barra de progreso
                  StreamBuilder<Duration>(
                    stream: widget.player.positionStream,
                    builder: (context, snapshot) {
                      final position = snapshot.data ?? Duration.zero;
                      final duration = widget.player.duration ?? Duration.zero;

                      return Column(
                        children: [
                          Slider(
                            activeColor: Colors.white,
                            inactiveColor: Colors.grey.shade600,
                            value: position.inSeconds.toDouble(),
                            max: duration.inSeconds > 0
                                ? duration.inSeconds.toDouble()
                                : 1.0,
                            onChanged: (value) {
                              widget.player.seek(
                                Duration(seconds: value.toInt()),
                              );
                            },
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(position),
                                style: const TextStyle(color: Colors.white),
                              ),
                              Text(
                                _formatDuration(duration),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }
}
