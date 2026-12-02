// lib/home.dart

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'equalizer_sheet.dart';
import 'player_page.dart';
import 'providers/playlist_provider.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _equalizerController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    // 7 pestañas completas: INICIO, PISTAS, PLAYLISTS, CARPETAS, ÁLBUMES, ARTISTAS, FAVORITOS
    _tabController = TabController(length: 7, vsync: this);
    _equalizerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _equalizerController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openFullPlayer(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const PlayerPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final slide = Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(curved);
          return SlideTransition(position: slide, child: child);
        },
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlaylistProvider>(
      builder: (context, provider, _) {
        final targetAccent = provider.accentColor;
        final targetSecondary = provider.secondaryColor;

        return TweenAnimationBuilder<Color?>(
          tween: ColorTween(begin: targetAccent, end: targetAccent),
          duration: const Duration(milliseconds: 600),
          builder: (context, animatedAccent, _) {
            final accent = animatedAccent ?? targetAccent;
            final baseBg = provider.pureAmoledBlack
                ? Colors.black
                : const Color(0xFF07070B);

            return Scaffold(
              backgroundColor: baseBg,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.0, -0.95),
                        radius: 1.25,
                        colors: [
                          accent.withValues(
                            alpha: provider.pureAmoledBlack ? 0.14 : 0.22,
                          ),
                          targetSecondary.withValues(
                            alpha: provider.pureAmoledBlack ? 0.05 : 0.10,
                          ),
                          baseBg,
                        ],
                      ),
                    ),
                  ),

                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        _buildTopAppBar(context, provider, accent),

                        TabBar(
                          controller: _tabController,
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          indicatorColor: accent,
                          indicatorWeight: 3,
                          labelColor: Colors.white,
                          unselectedLabelColor: Colors.grey.shade500,
                          dividerColor: Colors.white.withValues(alpha: 0.06),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          labelStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 1.1,
                          ),
                          tabs: const [
                            Tab(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.home_filled, size: 16),
                                  SizedBox(width: 6),
                                  Text('INICIO'),
                                ],
                              ),
                            ),
                            Tab(text: 'PISTAS'),
                            Tab(text: 'PLAYLISTS'),
                            Tab(text: 'CARPETAS'),
                            Tab(text: 'ÁLBUMES'),
                            Tab(text: 'ARTISTAS'),
                            Tab(text: 'FAVORITOS'),
                          ],
                        ),

                        Expanded(child: _buildBody(context, provider, accent)),
                      ],
                    ),
                  ),

                  if (provider.currentSong != null)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SafeArea(
                        top: false,
                        child: _MiniPlayerBar(
                          accent: accent,
                          secondaryColor: targetSecondary,
                          equalizerAnimation: _equalizerController,
                          onTap: () => _openFullPlayer(context),
                        ),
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

  Widget _buildTopAppBar(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          if (_isSearching)
            Expanded(
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: InputDecoration(
                    icon: Icon(Icons.search_rounded, color: accent, size: 20),
                    hintText: 'Buscar pista, artista o álbum...',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                  ),
                  onChanged: (value) {
                    provider.setSearchQuery(value);
                    if (_tabController.index != 1 && value.isNotEmpty) {
                      _tabController.animateTo(1);
                    }
                  },
                ),
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [accent, accent.withValues(alpha: 0.55)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Icon(
                Icons.graphic_eq_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'WAVVY',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 3.0,
                fontSize: 18,
              ),
            ),
            if (provider.sleepTimerRemaining != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bedtime_rounded, size: 13, color: accent),
                    const SizedBox(width: 4),
                    Text(
                      '${provider.sleepTimerRemaining!.inMinutes + 1}m',
                      style: TextStyle(
                        fontSize: 11,
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Spacer(),
          ],
          IconButton(
            tooltip: _isSearching ? 'Cerrar búsqueda' : 'Buscar canción',
            icon: Icon(
              _isSearching ? Icons.close_rounded : Icons.search_rounded,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  provider.setSearchQuery('');
                }
              });
            },
          ),
          IconButton(
            tooltip: 'Ecualizador DSP',
            icon: Icon(
              Icons.equalizer_rounded,
              color: provider.eqEnabled ? accent : Colors.white,
            ),
            onPressed: () => showEqualizerModal(context),
          ),
          IconButton(
            tooltip: 'Ordenar pistas',
            icon: const Icon(Icons.sort_rounded, color: Colors.white),
            onPressed: () => _showSortSheet(context, provider, accent),
          ),
          IconButton(
            tooltip: 'Configuración',
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsPage()));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
  ) {
    if (provider.isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: accent),
            const SizedBox(height: 16),
            Text(
              'Escaneando biblioteca musical...',
              style: TextStyle(color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    if (!provider.hasPermission) {
      return _buildEmptyOrPermissionState(
        icon: Icons.folder_off_rounded,
        title: 'Permiso de música requerido',
        subtitle:
            provider.errorMessage ??
            'Wavvy necesita acceso a tus archivos de audio para mostrar tu biblioteca.',
        buttonText: 'Conceder permiso',
        accent: accent,
        onPressed: provider.loadPlaylist,
      );
    }

    if (provider.playlist.isEmpty) {
      return _buildEmptyOrPermissionState(
        icon: Icons.music_off_rounded,
        title: 'No se encontraron canciones',
        subtitle:
            'Agrega archivos MP3, FLAC o WAV a tu dispositivo y vuelve a escanear.',
        buttonText: 'Volver a escanear',
        accent: accent,
        onPressed: provider.loadPlaylist,
      );
    }

    final bottomPadding = provider.currentSong != null ? 108.0 : 24.0;

    return TabBarView(
      controller: _tabController,
      children: [
        // 0. INICIO
        _buildMainDashboardTab(context, provider, accent, bottomPadding),
        // 1. PISTAS
        _buildTracksTab(context, provider, accent, bottomPadding),
        // 2. PLAYLISTS PERSONALIZADAS
        _buildPlaylistsTab(context, provider, accent, bottomPadding),
        // 3. EXPLORADOR DE CARPETAS
        _buildFoldersTab(context, provider, accent, bottomPadding),
        // 4. ÁLBUMES
        _buildAlbumsTab(context, provider, accent, bottomPadding),
        // 5. ARTISTAS
        _buildArtistsTab(context, provider, accent, bottomPadding),
        // 6. FAVORITOS
        _buildFavoritesTab(context, provider, accent, bottomPadding),
      ],
    );
  }

  /// Pantalla Main / Menú de Inicio Responsivo con "Tus Más Escuchadas"
  Widget _buildMainDashboardTab(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
    double bottomPadding,
  ) {
    final albums = provider.albumsMap.entries.toList();
    final folders = provider.foldersMap.entries.toList();
    final mostPlayed = provider.mostPlayedSongs;
    final recentAdded = provider.recentlyAddedSongs;
    final totalHours = (provider.totalLibraryDuration.inMinutes / 60.0)
        .toStringAsFixed(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;
        final horizontalPad = isWide ? 28.0 : 16.0;

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  16,
                  horizontalPad,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting().toUpperCase(),
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Tu Centro Musical',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.library_music_rounded,
                                size: 16,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${provider.playlist.length} pistas • ${totalHours}h',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Tarjeta Hero de Canción Activa o Recordada
                    _buildFeaturedNowPlayingCard(context, provider, accent),

                    const SizedBox(height: 18),

                    // Bento Grid Responsivo de Accesos Rápidos
                    GridView.count(
                      crossAxisCount: isWide ? 4 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: isWide ? 2.4 : 2.25,
                      children: [
                        _QuickActionCard(
                          icon: Icons.shuffle_rounded,
                          title: 'Mezcla Total',
                          subtitle: 'Aleatorio al instante',
                          gradientColors: [
                            accent.withValues(alpha: 0.85),
                            accent.withValues(alpha: 0.35),
                          ],
                          onTap: () {
                            provider.shuffleAll();
                            _openFullPlayer(context);
                          },
                        ),
                        _QuickActionCard(
                          icon: Icons.equalizer_rounded,
                          title: 'Ecualizador',
                          subtitle: provider.eqEnabled
                              ? 'Activo (${provider.eqPresetName})'
                              : '5 Bandas + Bass Boost',
                          gradientColors: const [
                            Color(0xFF7C3AED),
                            Color(0xFF3B0764),
                          ],
                          onTap: () => showEqualizerModal(context),
                        ),
                        _QuickActionCard(
                          icon: Icons.queue_music_rounded,
                          title: 'Playlists',
                          subtitle:
                              '${provider.customPlaylistNames.length} listas creadas',
                          gradientColors: const [
                            Color(0xFF0284C7),
                            Color(0xFF0C4A6E),
                          ],
                          onTap: () => _tabController.animateTo(2),
                        ),
                        _QuickActionCard(
                          icon: Icons.folder_copy_rounded,
                          title: 'Carpetas',
                          subtitle: '${folders.length} directorios',
                          gradientColors: const [
                            Color(0xFF059669),
                            Color(0xFF064E3B),
                          ],
                          onTap: () => _tabController.animateTo(3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // SECCIÓN ESTRELLA: TUS MÁS ESCUCHADAS (Con medallas #1, #2, #3)
            if (mostPlayed.isNotEmpty)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                      title: 'Tus Más Escuchadas 🔥',
                      actionText: 'Reproducir top',
                      accent: accent,
                      horizontalPad: horizontalPad,
                      onAction: () {
                        provider.playSong(
                          mostPlayed.first,
                          contextQueue: mostPlayed,
                          contextTitle: 'Tus Más Escuchadas',
                        );
                        _openFullPlayer(context);
                      },
                    ),
                    SizedBox(
                      height: 158,
                      child: ListView.separated(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPad,
                        ),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: math.min(mostPlayed.length, 8),
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final song = mostPlayed[index];
                          final plays = provider.getPlayCount(song.id);
                          return SizedBox(
                            width: 132,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                provider.playSong(
                                  song,
                                  contextQueue: mostPlayed,
                                  contextTitle: 'Tus Más Escuchadas',
                                );
                                _openFullPlayer(context);
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          QueryArtworkWidget(
                                            id: song.id,
                                            type: ArtworkType.AUDIO,
                                            artworkFit: BoxFit.cover,
                                            keepOldArtwork: true,
                                            nullArtworkWidget: Container(
                                              color: const Color(0xFF181824),
                                              child: Icon(
                                                Icons.music_note_rounded,
                                                size: 42,
                                                color: accent,
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            left: 6,
                                            top: 6,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: accent,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '#${index + 1}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            right: 6,
                                            bottom: 6,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(
                                                  alpha: 0.75,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${plays}x',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    song.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  Text(
                                    song.artist ?? 'Artista desconocido',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.grey.shade400,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

            // Carrusel Horizontal de Álbumes Destacados
            if (albums.isNotEmpty)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                      title: 'Álbumes Destacados',
                      actionText: 'Ver todos',
                      accent: accent,
                      horizontalPad: horizontalPad,
                      onAction: () => _tabController.animateTo(4),
                    ),
                    SizedBox(
                      height: 188,
                      child: ListView.separated(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPad,
                        ),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: math.min(albums.length, 10),
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, index) {
                          final entry = albums[index];
                          final firstSong = entry.value.first;
                          return SizedBox(
                            width: 138,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _showGroupSongsSheet(
                                context,
                                title: entry.key,
                                subtitle:
                                    '${firstSong.artist ?? "Artista desconocido"} • ${entry.value.length} pistas',
                                songs: entry.value,
                                artworkSongId: firstSong.id,
                                accent: accent,
                                contextTitle: 'Álbum: ${entry.key}',
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(18),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          QueryArtworkWidget(
                                            id: firstSong.id,
                                            type: ArtworkType.AUDIO,
                                            artworkFit: BoxFit.cover,
                                            keepOldArtwork: true,
                                            nullArtworkWidget: Container(
                                              color: const Color(0xFF181824),
                                              child: Icon(
                                                Icons.album_rounded,
                                                size: 48,
                                                color: accent.withValues(
                                                  alpha: 0.6,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            right: 8,
                                            bottom: 8,
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(
                                                  alpha: 0.7,
                                                ),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.play_arrow_rounded,
                                                color: accent,
                                                size: 18,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    entry.key,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    firstSong.artist ?? 'Artista desconocido',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.grey.shade400,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

            // Lista de Recién Agregadas
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _buildSectionHeader(
                  title: 'Recién Agregadas',
                  actionText: 'Todas las pistas',
                  accent: accent,
                  horizontalPad: horizontalPad,
                  onAction: () => _tabController.animateTo(1),
                ),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.only(
                left: horizontalPad - 8,
                right: horizontalPad - 8,
                bottom: bottomPadding,
              ),
              sliver: SliverList.builder(
                itemCount: math.min(recentAdded.length, 8),
                itemBuilder: (context, index) {
                  final song = recentAdded[index];
                  return _SongTile(
                    song: song,
                    accent: accent,
                    equalizerAnimation: _equalizerController,
                    onTap: () {
                      provider.playSong(
                        song,
                        contextQueue: recentAdded,
                        contextTitle: 'Recién Agregadas',
                      );
                      _openFullPlayer(context);
                    },
                    onShowOptions: () =>
                        _showSongOptionsSheet(context, provider, song, accent),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  /// Pestaña de Playlists Personalizadas creadas por el usuario
  Widget _buildPlaylistsTab(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
    double bottomPadding,
  ) {
    final playlists = provider.customPlaylistsMap.entries.toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                '${playlists.length} playlists personales',
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Nueva Playlist',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                onPressed: () =>
                    _showCreatePlaylistDialog(context, provider, accent),
              ),
            ],
          ),
        ),
        Expanded(
          child: playlists.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.queue_music_rounded,
                          size: 56,
                          color: accent.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Crea tu primera Playlist',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Organiza tus canciones para entrenar, viajar o estudiar usando el botón "Nueva Playlist" o desde el menú ⋮ de cualquier pista.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
                  itemCount: playlists.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final name = playlists[index].key;
                    final songs = playlists[index].value;
                    final firstSong = songs.isNotEmpty ? songs.first : null;

                    return Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF14141F),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: SizedBox(
                          width: 54,
                          height: 54,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: firstSong != null
                                ? QueryArtworkWidget(
                                    id: firstSong.id,
                                    type: ArtworkType.AUDIO,
                                    artworkFit: BoxFit.cover,
                                    keepOldArtwork: true,
                                    nullArtworkWidget: Container(
                                      color: const Color(0xFF1E1E2C),
                                      child: Icon(
                                        Icons.queue_music_rounded,
                                        color: accent,
                                      ),
                                    ),
                                  )
                                : Container(
                                    color: const Color(0xFF1E1E2C),
                                    child: Icon(
                                      Icons.queue_music_rounded,
                                      color: accent,
                                    ),
                                  ),
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Text(
                          '${songs.length} ${songs.length == 1 ? "pista" : "pistas"}',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 12.5,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (songs.isNotEmpty)
                              IconButton(
                                icon: Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: accent,
                                  size: 32,
                                ),
                                onPressed: () {
                                  provider.playSong(
                                    songs.first,
                                    contextQueue: songs,
                                    contextTitle: 'Playlist: $name',
                                  );
                                  _openFullPlayer(context);
                                },
                              ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.grey.shade500,
                              ),
                              onPressed: () => provider.deletePlaylist(name),
                            ),
                          ],
                        ),
                        onTap: () {
                          if (songs.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Agrega canciones a esta playlist desde el botón ⋮ de cualquier pista.',
                                ),
                              ),
                            );
                            return;
                          }
                          _showGroupSongsSheet(
                            context,
                            title: name,
                            subtitle: 'Playlist • ${songs.length} pistas',
                            songs: songs,
                            artworkSongId: firstSong!.id,
                            accent: accent,
                            contextTitle: 'Playlist: $name',
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// Pestaña Explorador de Carpetas (Estilo BlackPlayer / Stellio)
  Widget _buildFoldersTab(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
    double bottomPadding,
  ) {
    final folders = provider.foldersMap.entries.toList();

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
      itemCount: folders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final fullPath = folders[index].key;
        final folderSongs = folders[index].value;
        final parts = fullPath.split('/');
        final folderName = parts.isNotEmpty && parts.last.isNotEmpty
            ? parts.last
            : fullPath;

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF14141F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.folder_rounded, color: accent, size: 26),
            ),
            title: Text(
              folderName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            subtitle: Text(
              '${folderSongs.length} pistas • $fullPath',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11.5),
            ),
            trailing: IconButton(
              icon: Icon(
                Icons.play_circle_fill_rounded,
                color: accent,
                size: 30,
              ),
              onPressed: () {
                provider.playSong(
                  folderSongs.first,
                  contextQueue: folderSongs,
                  contextTitle: 'Carpeta: $folderName',
                );
                _openFullPlayer(context);
              },
            ),
            onTap: () => _showGroupSongsSheet(
              context,
              title: folderName,
              subtitle: '${folderSongs.length} pistas • $fullPath',
              songs: folderSongs,
              artworkSongId: folderSongs.first.id,
              accent: accent,
              contextTitle: 'Carpeta: $folderName',
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeaturedNowPlayingCard(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
  ) {
    final song = provider.currentSong ?? provider.playlist.first;
    final isPlaying = provider.currentSong != null && provider.isPlaying;

    return GestureDetector(
      onTap: () {
        if (provider.currentSong == null) {
          provider.playSong(song);
        }
        _openFullPlayer(context);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.35),
              provider.secondaryColor.withValues(alpha: 0.45),
              const Color(0xFF14141F),
            ],
          ),
          border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Hero(
              tag: 'player_artwork_${song.id}',
              child: SizedBox(
                width: 78,
                height: 78,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: QueryArtworkWidget(
                    id: song.id,
                    type: ArtworkType.AUDIO,
                    artworkFit: BoxFit.cover,
                    keepOldArtwork: true,
                    nullArtworkWidget: Container(
                      color: const Color(0xFF1E1E2C),
                      child: Icon(
                        Icons.music_note_rounded,
                        color: accent,
                        size: 36,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          provider.currentSong != null
                              ? (isPlaying
                                    ? 'SONANDO AHORA'
                                    : 'CONTINUAR ESCUCHANDO')
                              : 'SUGERENCIA PARA TI',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.95),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${song.artist ?? "Artista desconocido"} • ${provider.queueTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade300, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: accent,
                minimumSize: const Size(48, 48),
              ),
              icon: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 28,
              ),
              onPressed: () {
                if (provider.currentSong == null) {
                  provider.playSong(song);
                  _openFullPlayer(context);
                } else {
                  provider.togglePlayPause();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String actionText,
    required Color accent,
    required double horizontalPad,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: Text(
              actionText,
              style: TextStyle(
                color: accent,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTracksTab(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
    double bottomPadding,
  ) {
    final songs = provider.filteredSongs;

    if (songs.isEmpty) {
      return Center(
        child: Text(
          'Sin resultados para "${provider.searchQuery}"',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 15),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxContentWidth = constraints.maxWidth > 840
            ? 840.0
            : constraints.maxWidth;

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    children: [
                      Text(
                        '${songs.length} pistas',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.06),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        icon: Icon(
                          Icons.shuffle_rounded,
                          size: 17,
                          color: accent,
                        ),
                        label: const Text(
                          'Aleatorio',
                          style: TextStyle(fontSize: 12.5),
                        ),
                        onPressed: () {
                          provider.shuffleAll(
                            customList: songs,
                            title: 'Todas las pistas',
                          );
                          _openFullPlayer(context);
                        },
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text(
                          'Reproducir',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          provider.playSong(
                            songs.first,
                            contextQueue: songs,
                            contextTitle: 'Todas las pistas',
                          );
                          _openFullPlayer(context);
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: bottomPadding, top: 4),
                    itemCount: songs.length,
                    itemBuilder: (context, index) {
                      final song = songs[index];
                      return _SongTile(
                        song: song,
                        accent: accent,
                        equalizerAnimation: _equalizerController,
                        onTap: () {
                          final wasAlreadySelected =
                              provider.currentSong?.id == song.id;
                          if (!wasAlreadySelected) {
                            provider.playSong(
                              song,
                              contextQueue: songs,
                              contextTitle: 'Todas las pistas',
                            );
                          }
                          _openFullPlayer(context);
                        },
                        onShowOptions: () => _showSongOptionsSheet(
                          context,
                          provider,
                          song,
                          accent,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAlbumsTab(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
    double bottomPadding,
  ) {
    final albums = provider.albumsMap.entries.toList();

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 210,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.78,
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final albumName = albums[index].key;
        final albumSongs = albums[index].value;
        final firstSong = albumSongs.first;

        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showGroupSongsSheet(
            context,
            title: albumName,
            subtitle:
                '${firstSong.artist ?? "Artista desconocido"} • ${albumSongs.length} pistas',
            songs: albumSongs,
            artworkSongId: firstSong.id,
            accent: accent,
            contextTitle: 'Álbum: $albumName',
          ),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF14141F),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        QueryArtworkWidget(
                          id: firstSong.id,
                          type: ArtworkType.AUDIO,
                          artworkFit: BoxFit.cover,
                          keepOldArtwork: true,
                          nullArtworkWidget: Container(
                            color: const Color(0xFF1E1E2A),
                            child: Icon(
                              Icons.album_rounded,
                              size: 54,
                              color: accent.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${albumSongs.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        albumName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        firstSong.artist ?? 'Artista desconocido',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtistsTab(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
    double bottomPadding,
  ) {
    final artists = provider.artistsMap.entries.toList();

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
      itemCount: artists.length,
      separatorBuilder: (_, _) =>
          Divider(color: Colors.white.withValues(alpha: 0.05), height: 1),
      itemBuilder: (context, index) {
        final artistName = artists[index].key;
        final artistSongs = artists[index].value;
        final firstSong = artistSongs.first;

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 6,
          ),
          leading: SizedBox(
            width: 52,
            height: 52,
            child: ClipOval(
              child: QueryArtworkWidget(
                id: firstSong.id,
                type: ArtworkType.AUDIO,
                artworkFit: BoxFit.cover,
                keepOldArtwork: true,
                nullArtworkWidget: Container(
                  color: const Color(0xFF1E1E2A),
                  child: Icon(Icons.person_rounded, color: accent),
                ),
              ),
            ),
          ),
          title: Text(
            artistName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            '${artistSongs.length} ${artistSongs.length == 1 ? "canción" : "canciones"}',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12.5),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: Colors.grey.shade600,
          ),
          onTap: () => _showGroupSongsSheet(
            context,
            title: artistName,
            subtitle: '${artistSongs.length} pistas disponibles',
            songs: artistSongs,
            artworkSongId: firstSong.id,
            accent: accent,
            contextTitle: 'Artista: $artistName',
          ),
        );
      },
    );
  }

  Widget _buildFavoritesTab(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
    double bottomPadding,
  ) {
    final favs = provider.favoriteSongs;
    if (favs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.favorite_border_rounded,
                size: 56,
                color: accent.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 14),
              const Text(
                'Aún no tienes favoritos',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Toca el corazón en cualquier canción o desde el reproductor para guardarla aquí.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13.5),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: bottomPadding, top: 8),
      itemCount: favs.length,
      itemBuilder: (context, index) {
        final song = favs[index];
        return _SongTile(
          song: song,
          accent: accent,
          equalizerAnimation: _equalizerController,
          onTap: () {
            provider.playSong(
              song,
              contextQueue: favs,
              contextTitle: 'Tus Favoritos',
            );
            _openFullPlayer(context);
          },
          onShowOptions: () =>
              _showSongOptionsSheet(context, provider, song, accent),
        );
      },
    );
  }

  /// Menú contextual de 3 puntos (⋮) para cada canción
  void _showSongOptionsSheet(
    BuildContext context,
    PlaylistProvider provider,
    SongModel song,
    Color accent,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: SizedBox(
                    width: 48,
                    height: 48,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: QueryArtworkWidget(
                        id: song.id,
                        type: ArtworkType.AUDIO,
                        artworkFit: BoxFit.cover,
                        nullArtworkWidget: Container(
                          color: const Color(0xFF1E1E2A),
                          child: Icon(Icons.music_note_rounded, color: accent),
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    '${song.artist ?? "Artista desconocido"} • ${provider.getPlayCount(song.id)} reproducciones',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                ),
                const Divider(height: 1, color: Colors.white10),
                ListTile(
                  leading: Icon(Icons.playlist_play_rounded, color: accent),
                  title: const Text(
                    'Reproducir a continuación',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    provider.playNextInQueue(song);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('"${song.title}" sonará a continuación.'),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(Icons.add_to_queue_rounded, color: accent),
                  title: const Text(
                    'Agregar al final de la cola',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    provider.addToQueue(song);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('"${song.title}" agregada a la cola.'),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(Icons.playlist_add_rounded, color: accent),
                  title: const Text(
                    'Agregar a una Playlist...',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showAddToPlaylistDialog(context, provider, song, accent);
                  },
                ),
                if (song.album != null && song.album!.trim().isNotEmpty)
                  ListTile(
                    leading: const Icon(
                      Icons.album_outlined,
                      color: Colors.white70,
                    ),
                    title: Text(
                      'Ir al álbum "${song.album}"',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      final albumSongs =
                          provider.albumsMap[song.album!] ?? [song];
                      _showGroupSongsSheet(
                        context,
                        title: song.album!,
                        subtitle: '${albumSongs.length} pistas',
                        songs: albumSongs,
                        artworkSongId: song.id,
                        accent: accent,
                        contextTitle: 'Álbum: ${song.album}',
                      );
                    },
                  ),
                if (song.artist != null && song.artist!.trim().isNotEmpty)
                  ListTile(
                    leading: const Icon(
                      Icons.person_outline_rounded,
                      color: Colors.white70,
                    ),
                    title: Text(
                      'Ir al artista "${song.artist}"',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      final artistSongs =
                          provider.artistsMap[song.artist!] ?? [song];
                      _showGroupSongsSheet(
                        context,
                        title: song.artist!,
                        subtitle: '${artistSongs.length} pistas',
                        songs: artistSongs,
                        artworkSongId: song.id,
                        accent: accent,
                        contextTitle: 'Artista: ${song.artist}',
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCreatePlaylistDialog(
    BuildContext context,
    PlaylistProvider provider,
    Color accent, {
    SongModel? songToAdd,
  }) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF161622),
          title: const Text(
            'Nueva Playlist',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Ej. Gym, Viaje, Favoritas...',
              hintStyle: TextStyle(color: Colors.grey.shade500),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: accent),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: accent, width: 2),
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
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  provider.createPlaylist(name);
                  if (songToAdd != null) {
                    provider.addSongToPlaylist(name, songToAdd.id);
                  }
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );
  }

  void _showAddToPlaylistDialog(
    BuildContext context,
    PlaylistProvider provider,
    SongModel song,
    Color accent,
  ) {
    final names = provider.customPlaylistNames;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Text(
                    'Agregar a Playlist',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(
                    Icons.add_circle_outline_rounded,
                    color: accent,
                  ),
                  title: Text(
                    'Crear nueva Playlist...',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showCreatePlaylistDialog(
                      context,
                      provider,
                      accent,
                      songToAdd: song,
                    );
                  },
                ),
                for (final name in names)
                  ListTile(
                    leading: const Icon(
                      Icons.queue_music_rounded,
                      color: Colors.white70,
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      provider.addSongToPlaylist(name, song.id);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Agregada a "$name"')),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyOrPermissionState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required Color accent,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: accent),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              onPressed: onPressed,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(buttonText),
            ),
          ],
        ),
      ),
    );
  }

  void _showGroupSongsSheet(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<SongModel> songs,
    required int artworkSongId,
    required Color accent,
    String? contextTitle,
  }) {
    final provider = context.read<PlaylistProvider>();
    final effectiveContext = contextTitle ?? title;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12121A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.92,
          minChildSize: 0.4,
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
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: QueryArtworkWidget(
                            id: artworkSongId,
                            type: ArtworkType.AUDIO,
                            artworkFit: BoxFit.cover,
                            nullArtworkWidget: Container(
                              color: const Color(0xFF1E1E2A),
                              child: Icon(
                                Icons.music_note_rounded,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Aleatorio',
                        icon: Icon(Icons.shuffle_rounded, color: accent),
                        onPressed: () {
                          Navigator.pop(ctx);
                          provider.shuffleAll(
                            customList: songs,
                            title: effectiveContext,
                          );
                          _openFullPlayer(context);
                        },
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: accent),
                        icon: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          provider.playSong(
                            songs.first,
                            contextQueue: songs,
                            contextTitle: effectiveContext,
                          );
                          _openFullPlayer(context);
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Colors.white10),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: songs.length,
                    itemBuilder: (_, idx) {
                      final song = songs[idx];
                      return _SongTile(
                        song: song,
                        accent: accent,
                        equalizerAnimation: _equalizerController,
                        onTap: () {
                          Navigator.pop(ctx);
                          provider.playSong(
                            song,
                            contextQueue: songs,
                            contextTitle: effectiveContext,
                          );
                          _openFullPlayer(context);
                        },
                        onShowOptions: () => _showSongOptionsSheet(
                          context,
                          provider,
                          song,
                          accent,
                        ),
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
  }

  void _showSortSheet(
    BuildContext context,
    PlaylistProvider provider,
    Color accent,
  ) {
    final options = [
      (SongSortOption.title, 'Título (A - Z)', Icons.sort_by_alpha_rounded),
      (SongSortOption.artist, 'Artista', Icons.person_outline_rounded),
      (SongSortOption.album, 'Álbum', Icons.album_outlined),
      (
        SongSortOption.dateAdded,
        'Fecha agregada',
        Icons.calendar_today_outlined,
      ),
      (SongSortOption.duration, 'Duración', Icons.timer_outlined),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ordenar biblioteca por',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        icon: Icon(
                          provider.sortAscending
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          size: 16,
                          color: accent,
                        ),
                        label: Text(
                          provider.sortAscending ? 'Ascendente' : 'Descendente',
                          style: TextStyle(color: accent),
                        ),
                        onPressed: () {
                          provider.setSortOption(
                            provider.sortOption,
                            ascending: !provider.sortAscending,
                          );
                          Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                ),
                for (final item in options)
                  ListTile(
                    leading: Icon(
                      item.$3,
                      color: provider.sortOption == item.$1
                          ? accent
                          : Colors.grey.shade400,
                    ),
                    title: Text(
                      item.$2,
                      style: TextStyle(
                        color: provider.sortOption == item.$1
                            ? accent
                            : Colors.white,
                        fontWeight: provider.sortOption == item.$1
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: provider.sortOption == item.$1
                        ? Icon(Icons.check_rounded, color: accent)
                        : null,
                    onTap: () {
                      provider.setSortOption(item.$1);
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
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  final SongModel song;
  final Color accent;
  final Animation<double> equalizerAnimation;
  final VoidCallback onTap;
  final VoidCallback? onShowOptions;

  const _SongTile({
    required this.song,
    required this.accent,
    required this.equalizerAnimation,
    required this.onTap,
    this.onShowOptions,
  });

  String _formatMillis(int? millis) {
    if (millis == null || millis <= 0) return '--:--';
    final d = Duration(milliseconds: millis);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlaylistProvider>();
    final isCurrent = provider.currentSong?.id == song.id;
    final isFav = provider.isFavorite(song.id);

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: 16,
        right: 6,
        top: 2,
        bottom: 2,
      ),
      leading: SizedBox(
        width: 52,
        height: 52,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: QueryArtworkWidget(
                id: song.id,
                type: ArtworkType.AUDIO,
                artworkFit: BoxFit.cover,
                keepOldArtwork: true,
                nullArtworkWidget: Container(
                  color: const Color(0xFF181824),
                  child: Icon(
                    Icons.music_note_rounded,
                    color: isCurrent ? accent : Colors.grey.shade500,
                  ),
                ),
              ),
            ),
            if (isCurrent)
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent, width: 1.5),
                ),
                child: Center(
                  child: provider.isPlaying
                      ? _AnimatedEqualizerBars(
                          animation: equalizerAnimation,
                          color: accent,
                        )
                      : Icon(Icons.pause_rounded, color: accent, size: 22),
                ),
              ),
          ],
        ),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isCurrent ? accent : Colors.white,
          fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
          fontSize: 14.5,
        ),
      ),
      subtitle: Text(
        '${song.artist ?? "Artista desconocido"} • ${_formatMillis(song.duration)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.grey.shade400, fontSize: 12.2),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? accent : Colors.grey.shade600,
              size: 19,
            ),
            onPressed: () => provider.toggleFavorite(song.id),
          ),
          if (onShowOptions != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.more_vert_rounded,
                color: Colors.grey.shade500,
                size: 20,
              ),
              onPressed: onShowOptions,
            ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _AnimatedEqualizerBars extends StatelessWidget {
  final Animation<double> animation;
  final Color color;

  const _AnimatedEqualizerBars({required this.animation, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(3, (i) {
            final phase = (animation.value * 2 * math.pi) + (i * 1.1);
            final h = 6.0 + 13.0 * (0.5 + 0.5 * math.sin(phase));
            return Container(
              width: 3.5,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }
}

class _MiniPlayerBar extends StatelessWidget {
  final Color accent;
  final Color secondaryColor;
  final Animation<double> equalizerAnimation;
  final VoidCallback onTap;

  const _MiniPlayerBar({
    required this.accent,
    required this.secondaryColor,
    required this.equalizerAnimation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlaylistProvider>();
    final song = provider.currentSong;
    if (song == null) return const SizedBox.shrink();

    final totalMs = provider.totalDuration.inMilliseconds;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: GestureDetector(
        onTap: onTap,
        onHorizontalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) < -250) {
            provider.playNextSong();
          } else if ((details.primaryVelocity ?? 0) > 250) {
            provider.playPreviousSong();
          }
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    secondaryColor.withValues(alpha: 0.88),
                    const Color(0xFF141420).withValues(alpha: 0.94),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: accent.withValues(alpha: 0.35),
                  width: 1.1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Hero(
                          tag: 'mini_artwork_${song.id}',
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: QueryArtworkWidget(
                                id: song.id,
                                type: ArtworkType.AUDIO,
                                artworkFit: BoxFit.cover,
                                keepOldArtwork: true,
                                nullArtworkWidget: Container(
                                  color: const Color(0xFF232332),
                                  child: Icon(
                                    Icons.music_note_rounded,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  if (provider.isPlaying) ...[
                                    _AnimatedEqualizerBars(
                                      animation: equalizerAnimation,
                                      color: accent,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Expanded(
                                    child: Text(
                                      song.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                song.artist ?? 'Artista desconocido',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.grey.shade300,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            provider.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                            color: accent,
                            size: 34,
                          ),
                          onPressed: provider.togglePlayPause,
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                          onPressed: provider.playNextSong,
                        ),
                      ],
                    ),
                  ),
                  StreamBuilder<Duration>(
                    stream: provider.positionStream,
                    initialData: provider.currentDuration,
                    builder: (context, snapshot) {
                      final posMs = snapshot.data?.inMilliseconds ?? 0;
                      final progress = totalMs > 0
                          ? (posMs / totalMs).clamp(0.0, 1.0)
                          : 0.0;
                      return LinearProgressIndicator(
                        value: progress,
                        minHeight: 3.0,
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
