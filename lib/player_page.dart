// lib/player_page.dart

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'equalizer_sheet.dart';
import 'providers/playlist_provider.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _showLyricsView = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  String _getAudioBadge(SongModel song) {
    final ext = (song.fileExtension).toUpperCase();
    final sizeMb = (song.size / (1024 * 1024)).toStringAsFixed(1);
    return '${ext.isEmpty ? "AUDIO" : ext} • $sizeMb MB';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlaylistProvider>(
      builder: (context, provider, _) {
        final currentSong = provider.currentSong;
        final isPlaying = provider.isPlaying;
        final totalDuration = provider.totalDuration;
        final targetAccent = provider.accentColor;
        final targetSecondary = provider.secondaryColor;
        final targetDarkBg = provider.darkArtworkColor;

        if (currentSong == null) {
          return Scaffold(
            backgroundColor: const Color(0xFF07070B),
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Colors.white,
                  size: 32,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            body: const Center(
              child: Text(
                'No hay ninguna pista seleccionada',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        final isFav = provider.isFavorite(currentSong.id);

        return TweenAnimationBuilder<Color?>(
          tween: ColorTween(begin: targetAccent, end: targetAccent),
          duration: const Duration(milliseconds: 650),
          builder: (context, animatedAccent, _) {
            final accent = animatedAccent ?? targetAccent;

            return Scaffold(
              backgroundColor: targetDarkBg,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  if (!provider.pureAmoledBlack)
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 550),
                      child: SizedBox.expand(
                        key: ValueKey<int>(currentSong.id),
                        child: QueryArtworkWidget(
                          id: currentSong.id,
                          type: ArtworkType.AUDIO,
                          artworkFit: BoxFit.cover,
                          keepOldArtwork: true,
                          nullArtworkWidget: Container(color: targetDarkBg),
                        ),
                      ),
                    ),

                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 42, sigmaY: 42),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 650),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.48, 1.0],
                          colors: provider.pureAmoledBlack
                              ? [Colors.black, Colors.black, Colors.black]
                              : [
                                  targetSecondary.withValues(alpha: 0.62),
                                  targetDarkBg.withValues(alpha: 0.86),
                                  targetDarkBg,
                                ],
                        ),
                      ),
                    ),
                  ),

                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, _) {
                      final wave = isPlaying
                          ? 0.5 +
                                0.5 *
                                    math.sin(
                                      _pulseController.value * 2 * math.pi,
                                    )
                          : 0.2;
                      return IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: const Alignment(0.0, -0.25),
                              radius: 0.85 + (wave * 0.15),
                              colors: [
                                accent.withValues(alpha: 0.22 + (wave * 0.10)),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isLandscapeOrWide =
                            constraints.maxWidth >= 640 ||
                            constraints.maxWidth > constraints.maxHeight * 1.15;

                        if (isLandscapeOrWide) {
                          return _buildWideLayout(
                            context: context,
                            constraints: constraints,
                            provider: provider,
                            currentSong: currentSong,
                            isPlaying: isPlaying,
                            isFav: isFav,
                            totalDuration: totalDuration,
                            accent: accent,
                          );
                        }

                        return _buildPortraitLayout(
                          context: context,
                          constraints: constraints,
                          provider: provider,
                          currentSong: currentSong,
                          isPlaying: isPlaying,
                          isFav: isFav,
                          totalDuration: totalDuration,
                          accent: accent,
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPortraitLayout({
    required BuildContext context,
    required BoxConstraints constraints,
    required PlaylistProvider provider,
    required SongModel currentSong,
    required bool isPlaying,
    required bool isFav,
    required Duration totalDuration,
    required Color accent,
  }) {
    final isCompactHeight = constraints.maxHeight < 660;
    final horizontalPad = (constraints.maxWidth * 0.06).clamp(16.0, 32.0);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPad,
        vertical: isCompactHeight ? 4.0 : 10.0,
      ),
      child: Column(
        children: [
          _buildTopHeader(context, provider, currentSong, isPlaying, accent),

          SizedBox(height: isCompactHeight ? 8 : 14),

          // Área Central: Portada Interactiva o Panel de Letras Sincronizadas (.LRC)
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: _showLyricsView
                  ? _buildSynchronizedLyricsPanel(
                      context: context,
                      provider: provider,
                      currentSong: currentSong,
                      accent: accent,
                    )
                  : Center(
                      child: _buildInteractiveArtwork(
                        provider: provider,
                        currentSong: currentSong,
                        isPlaying: isPlaying,
                        accent: accent,
                        maxSize: math.min(
                          constraints.maxWidth - (horizontalPad * 2),
                          constraints.maxHeight *
                              (isCompactHeight ? 0.36 : 0.42),
                        ),
                      ),
                    ),
            ),
          ),

          SizedBox(height: isCompactHeight ? 8 : 14),

          if (provider.showWaveVisualizer && !_showLyricsView) ...[
            _buildAnimatedWaveVisualizer(isPlaying: isPlaying, accent: accent),
            SizedBox(height: isCompactHeight ? 8 : 14),
          ],

          _buildSongMetadataRow(
            provider: provider,
            currentSong: currentSong,
            isFav: isFav,
            accent: accent,
          ),

          SizedBox(height: isCompactHeight ? 8 : 12),

          _buildSeekBar(
            context: context,
            provider: provider,
            totalDuration: totalDuration,
            accent: accent,
          ),

          SizedBox(height: isCompactHeight ? 6 : 12),

          _buildMainControls(
            provider: provider,
            isPlaying: isPlaying,
            accent: accent,
            isCompact: isCompactHeight,
          ),

          SizedBox(height: isCompactHeight ? 8 : 14),

          _buildAudiophileDock(context, provider, currentSong, accent),
        ],
      ),
    );
  }

  Widget _buildWideLayout({
    required BuildContext context,
    required BoxConstraints constraints,
    required PlaylistProvider provider,
    required SongModel currentSong,
    required bool isPlaying,
    required bool isFav,
    required Duration totalDuration,
    required Color accent,
  }) {
    final artworkSize = math.min(
      constraints.maxHeight * 0.72,
      constraints.maxWidth * 0.38,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        children: [
          _buildTopHeader(context, provider, currentSong, isPlaying, accent),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _showLyricsView
                      ? _buildSynchronizedLyricsPanel(
                          context: context,
                          provider: provider,
                          currentSong: currentSong,
                          accent: accent,
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: _buildInteractiveArtwork(
                                provider: provider,
                                currentSong: currentSong,
                                isPlaying: isPlaying,
                                accent: accent,
                                maxSize: artworkSize,
                              ),
                            ),
                            if (provider.showWaveVisualizer) ...[
                              const SizedBox(height: 14),
                              _buildAnimatedWaveVisualizer(
                                isPlaying: isPlaying,
                                accent: accent,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(width: 28),
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildSongMetadataRow(
                          provider: provider,
                          currentSong: currentSong,
                          isFav: isFav,
                          accent: accent,
                        ),
                        const SizedBox(height: 16),
                        _buildSeekBar(
                          context: context,
                          provider: provider,
                          totalDuration: totalDuration,
                          accent: accent,
                        ),
                        const SizedBox(height: 16),
                        _buildMainControls(
                          provider: provider,
                          isPlaying: isPlaying,
                          accent: accent,
                          isCompact: true,
                        ),
                        const SizedBox(height: 18),
                        _buildAudiophileDock(
                          context,
                          provider,
                          currentSong,
                          accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader(
    BuildContext context,
    PlaylistProvider provider,
    SongModel currentSong,
    bool isPlaying,
    Color accent,
  ) {
    final showBadge = provider.showAudioBadge;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'Minimizar reproductor',
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 32,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        Expanded(
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 12, color: accent),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      provider.queueTitle.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade300,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
              if (showBadge) ...[
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.40)),
                  ),
                  child: Text(
                    _getAudioBadge(currentSong),
                    style: TextStyle(
                      color: accent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          tooltip: 'Detalles técnicos',
          icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
          onPressed: () => _showSongInfoSheet(context, currentSong, accent),
        ),
      ],
    );
  }

  /// Panel de Letras Sincronizadas (.LRC y Editor integrado)
  Widget _buildSynchronizedLyricsPanel({
    required BuildContext context,
    required PlaylistProvider provider,
    required SongModel currentSong,
    required Color accent,
  }) {
    final lines = provider.getParsedLyricsForSong(currentSong);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.lyrics_rounded, color: accent, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'LETRAS SINCRONIZADAS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: Icon(Icons.edit_note_rounded, size: 18, color: accent),
                label: Text(
                  lines.isEmpty ? 'Agregar letra' : 'Editar',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () => _showEditLyricsDialog(
                  context,
                  provider,
                  currentSong,
                  accent,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white70,
                  size: 18,
                ),
                onPressed: () => setState(() => _showLyricsView = false),
              ),
            ],
          ),
          const Divider(height: 12, color: Colors.white12),
          Expanded(
            child: lines.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.music_note_outlined,
                          size: 42,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No se encontró letra para esta canción',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Coloca un archivo .lrc junto a tu MP3 o toca "Agregar letra" para pegarla aquí.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                : StreamBuilder<Duration>(
                    stream: provider.positionStream,
                    initialData: provider.currentDuration,
                    builder: (context, snapshot) {
                      final pos = snapshot.data ?? Duration.zero;
                      int activeIdx = 0;
                      final hasTimestamps = lines.any(
                        (l) => l.timestamp > Duration.zero,
                      );

                      if (hasTimestamps) {
                        for (int i = 0; i < lines.length; i++) {
                          if (pos >= lines[i].timestamp) {
                            activeIdx = i;
                          } else {
                            break;
                          }
                        }
                      }

                      return ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: lines.length,
                        itemBuilder: (context, index) {
                          final line = lines[index];
                          final isActive = hasTimestamps && index == activeIdx;

                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: hasTimestamps
                                ? () => provider.seek(line.timestamp)
                                : null,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 6,
                              ),
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 250),
                                style: TextStyle(
                                  color: isActive
                                      ? accent
                                      : (hasTimestamps
                                            ? Colors.white60
                                            : Colors.white),
                                  fontSize: isActive ? 17.5 : 14.5,
                                  fontWeight: isActive
                                      ? FontWeight.w900
                                      : FontWeight.w600,
                                  height: 1.35,
                                ),
                                child: Text(
                                  line.text,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showEditLyricsDialog(
    BuildContext context,
    PlaylistProvider provider,
    SongModel song,
    Color accent,
  ) {
    final controller = TextEditingController(
      text: provider.getRawLyricsForSong(song) ?? '',
    );
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF161622),
          title: Text(
            'Letra: ${song.title}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: TextField(
              controller: controller,
              maxLines: 10,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: InputDecoration(
                hintText:
                    'Pega la letra aquí...\nSoporta formato sincronizado [00:12.50] Verso',
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: accent),
              onPressed: () {
                provider.saveCustomLyrics(song.id, controller.text);
                Navigator.pop(ctx);
              },
              child: const Text('Guardar letra'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInteractiveArtwork({
    required PlaylistProvider provider,
    required SongModel currentSong,
    required bool isPlaying,
    required Color accent,
    required double maxSize,
  }) {
    final clampedSize = maxSize.clamp(140.0, 380.0);
    final shape = provider.artworkShape;
    final isVinyl = shape == ArtworkShapeOption.vinyl;
    final radius = isVinyl
        ? clampedSize / 2
        : (shape == ArtworkShapeOption.square ? 10.0 : 28.0);

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -250) {
          provider.playNextSong();
        } else if ((details.primaryVelocity ?? 0) > 250) {
          provider.playPreviousSong();
        }
      },
      onDoubleTap: () => setState(() => _showLyricsView = !_showLyricsView),
      child: AnimatedScale(
        scale: isPlaying ? 1.0 : 0.91,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutBack,
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final glow = isPlaying
                ? 0.30 + 0.14 * math.sin(_pulseController.value * 2 * math.pi)
                : 0.12;
            return Transform.rotate(
              angle: (isVinyl && isPlaying)
                  ? _pulseController.value * 2 * math.pi
                  : 0.0,
              child: Container(
                width: clampedSize,
                height: clampedSize,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: accent.withValues(alpha: isPlaying ? 0.50 : 0.18),
                    width: isVinyl ? 2.5 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: glow),
                      blurRadius: isPlaying ? 38 : 18,
                      spreadRadius: isPlaying ? 4 : 0,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: child,
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius - 1),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.94,
                          end: 1.0,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: SizedBox.expand(
                    key: ValueKey<int>(currentSong.id),
                    child: QueryArtworkWidget(
                      id: currentSong.id,
                      type: ArtworkType.AUDIO,
                      size: 600,
                      quality: 100,
                      artworkFit: BoxFit.cover,
                      keepOldArtwork: true,
                      nullArtworkWidget: Container(
                        color: const Color(0xFF161622),
                        child: Icon(
                          Icons.album_rounded,
                          size: clampedSize * 0.38,
                          color: accent.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                ),
                if (isVinyl)
                  Center(
                    child: Container(
                      width: clampedSize * 0.22,
                      height: clampedSize * 0.22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0A0A10),
                        border: Border.all(color: accent, width: 3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedWaveVisualizer({
    required bool isPlaying,
    required Color accent,
  }) {
    return SizedBox(
      height: 24,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(22, (i) {
              final centerFactor = 1.0 - ((i - 10.5).abs() / 11.5);
              final phase = (_pulseController.value * 2 * math.pi) + (i * 0.55);
              final wave = isPlaying
                  ? (0.3 + 0.7 * (0.5 + 0.5 * math.sin(phase))) * centerFactor
                  : 0.18 * centerFactor;
              final barHeight = (4.0 + (20.0 * wave)).clamp(4.0, 24.0);

              return Container(
                width: 3.5,
                height: barHeight,
                margin: const EdgeInsets.symmetric(horizontal: 2.2),
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: (0.35 + wave * 0.65).clamp(0.25, 1.0),
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildSongMetadataRow({
    required PlaylistProvider provider,
    required SongModel currentSong,
    required bool isFav,
    required Color accent,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                currentSong.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${currentSong.artist ?? "Artista desconocido"} • ${currentSong.album ?? "Álbum desconocido"}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey.shade300,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            color: isFav
                ? accent.withValues(alpha: 0.20)
                : Colors.white.withValues(alpha: 0.07),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            tooltip: isFav ? 'Quitar de favoritos' : 'Añadir a favoritos',
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? accent : Colors.white70,
              size: 26,
            ),
            onPressed: () => provider.toggleFavorite(currentSong.id),
          ),
        ),
      ],
    );
  }

  Widget _buildSeekBar({
    required BuildContext context,
    required PlaylistProvider provider,
    required Duration totalDuration,
    required Color accent,
  }) {
    return StreamBuilder<Duration>(
      stream: provider.positionStream,
      initialData: provider.currentDuration,
      builder: (context, snapshot) {
        final currentPosition = snapshot.data ?? Duration.zero;
        final maxSeconds = totalDuration.inSeconds > 0
            ? totalDuration.inSeconds.toDouble()
            : 1.0;
        final currentSeconds = currentPosition.inSeconds.toDouble().clamp(
          0.0,
          maxSeconds,
        );

        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 5.0,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 7.5,
                ),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                activeTrackColor: accent,
                thumbColor: Colors.white,
                inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
              ),
              child: Slider(
                value: currentSeconds,
                min: 0.0,
                max: maxSeconds,
                onChanged: (value) {
                  provider.seek(Duration(seconds: value.toInt()));
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(currentPosition),
                    style: TextStyle(
                      color: accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _formatDuration(totalDuration),
                    style: TextStyle(
                      color: Colors.grey.shade300,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMainControls({
    required PlaylistProvider provider,
    required bool isPlaying,
    required Color accent,
    required bool isCompact,
  }) {
    final playBtnSize = isCompact ? 64.0 : 74.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'Modo aleatorio',
          icon: Icon(
            Icons.shuffle_rounded,
            color: provider.isShuffleEnabled ? accent : Colors.white60,
            size: 26,
          ),
          onPressed: provider.toggleShuffle,
        ),
        IconButton(
          tooltip: 'Anterior',
          icon: const Icon(
            Icons.skip_previous_rounded,
            color: Colors.white,
            size: 38,
          ),
          onPressed: provider.playPreviousSong,
        ),
        GestureDetector(
          onTap: provider.togglePlayPause,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: playBtnSize,
            height: playBtnSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent,
                  HSLColor.fromColor(accent)
                      .withLightness(
                        (HSLColor.fromColor(accent).lightness - 0.14).clamp(
                          0.25,
                          0.85,
                        ),
                      )
                      .toColor(),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.50),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: Colors.white,
              size: isCompact ? 36 : 42,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Siguiente',
          icon: const Icon(
            Icons.skip_next_rounded,
            color: Colors.white,
            size: 38,
          ),
          onPressed: provider.playNextSong,
        ),
        IconButton(
          tooltip: 'Modo de repetición',
          icon: Icon(
            provider.repeatMode == RepeatModeOption.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            color: provider.repeatMode == RepeatModeOption.off
                ? Colors.white60
                : accent,
            size: 26,
          ),
          onPressed: provider.cycleRepeatMode,
        ),
      ],
    );
  }

  /// Dock inferior audiófilo con Ecualizador, Letras, Velocidad, Timer y Cola Reordenable
  Widget _buildAudiophileDock(
    BuildContext context,
    PlaylistProvider provider,
    SongModel currentSong,
    Color accent,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // 1. Ecualizador DSP
          _dockButton(
            icon: Icons.equalizer_rounded,
            label: 'EQ',
            isActive: provider.eqEnabled,
            accent: accent,
            onTap: () => showEqualizerModal(context),
          ),

          // 2. Letras sincronizadas
          _dockButton(
            icon: Icons.lyrics_rounded,
            label: 'Letra',
            isActive: _showLyricsView,
            accent: accent,
            onTap: () => setState(() => _showLyricsView = !_showLyricsView),
          ),

          // 3. Velocidad
          _dockButton(
            icon: Icons.speed_rounded,
            label: '${provider.playbackSpeed}x',
            isActive: provider.playbackSpeed != 1.0,
            accent: accent,
            onTap: () => _showSpeedSheet(context, provider, accent),
          ),

          // 4. Temporizador
          _dockButton(
            icon: Icons.bedtime_outlined,
            label: provider.sleepTimerRemaining != null
                ? '${provider.sleepTimerRemaining!.inMinutes + 1}m'
                : 'Timer',
            isActive: provider.sleepTimerRemaining != null,
            accent: accent,
            onTap: () => _showSleepTimerSheet(context, provider, accent),
          ),

          // 5. Cola de reproducción reordenable
          _dockButton(
            icon: Icons.queue_music_rounded,
            label: 'Cola',
            isActive: true,
            accent: accent,
            onTap: () => _showQueueSheet(context, provider, accent),
          ),
        ],
      ),
    );
  }

  Widget _dockButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: isActive ? accent : Colors.white70),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive ? accent : Colors.white70,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSpeedSheet(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
  ) {
    final speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Velocidad de reproducción',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final s in speeds)
                      ChoiceChip(
                        label: Text('${s}x'),
                        selected: provider.playbackSpeed == s,
                        selectedColor: accent,
                        labelStyle: TextStyle(
                          color: provider.playbackSpeed == s
                              ? Colors.white
                              : Colors.grey.shade300,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) {
                          provider.setPlaybackSpeed(s);
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSleepTimerSheet(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
  ) {
    final options = [
      (const Duration(minutes: 5), '5 minutos'),
      (const Duration(minutes: 15), '15 minutos'),
      (const Duration(minutes: 30), '30 minutos'),
      (const Duration(minutes: 60), '1 hora'),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Temporizador de apagado (Sleep Timer)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                for (final opt in options)
                  ListTile(
                    leading: Icon(Icons.timer_outlined, color: accent),
                    title: Text(
                      opt.$2,
                      style: const TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      provider.setSleepTimer(opt.$1);
                      Navigator.pop(ctx);
                    },
                  ),
                if (provider.sleepTimerRemaining != null)
                  ListTile(
                    leading: const Icon(
                      Icons.cancel_outlined,
                      color: Colors.redAccent,
                    ),
                    title: const Text(
                      'Desactivar temporizador',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    onTap: () {
                      provider.setSleepTimer(null);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Cola de reproducción interactiva con soporte Drag & Drop
  void _showQueueSheet(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12121A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<PlaylistProvider>(
          builder: (context, prov, _) {
            final songs = prov.activeQueue;
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.92,
              minChildSize: 0.35,
              builder: (_, scrollController) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade700,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(Icons.queue_music_rounded, color: accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prov.queueTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${songs.length} pistas • Mantén presionado ≡ para reordenar',
                                  style: TextStyle(
                                    color: Colors.grey.shade400,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Colors.white10),
                    Expanded(
                      child: ReorderableListView.builder(
                        scrollController: scrollController,
                        itemCount: songs.length,
                        onReorder: prov.reorderQueue,
                        itemBuilder: (_, index) {
                          final song = songs[index];
                          final isCurrent = prov.currentSongIndex == index;
                          return ListTile(
                            key: ValueKey('queue_${index}_${song.id}'),
                            leading: Icon(
                              isCurrent
                                  ? Icons.equalizer_rounded
                                  : Icons.music_note_rounded,
                              color: isCurrent ? accent : Colors.grey.shade500,
                            ),
                            title: Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isCurrent ? accent : Colors.white,
                                fontWeight: isCurrent
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              song.artist ?? 'Artista desconocido',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12,
                              ),
                            ),
                            trailing: ReorderableDragStartListener(
                              index: index,
                              child: Icon(
                                Icons.drag_handle_rounded,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            onTap: () {
                              prov.setCurrentSongIndex(index);
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _showSongInfoSheet(BuildContext context, SongModel song, Color accent) {
    final provider = context.read<PlaylistProvider>();
    final sizeMb = (song.size / (1024 * 1024)).toStringAsFixed(2);
    final plays = provider.getPlayCount(song.id);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.graphic_eq_rounded, color: accent),
                    const SizedBox(width: 8),
                    const Text(
                      'Información técnica de la pista',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _infoRow('Título', song.title),
                _infoRow('Artista', song.artist ?? 'Artista desconocido'),
                _infoRow('Álbum', song.album ?? 'Álbum desconocido'),
                _infoRow(
                  'Formato / Tamaño',
                  '${song.fileExtension.toUpperCase()} • $sizeMb MB',
                ),
                _infoRow('Veces reproducida', '$plays veces'),
                _infoRow('Ubicación', song.data),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}
