// lib/settings_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'equalizer_sheet.dart';
import 'providers/playlist_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlaylistProvider>(
      builder: (context, provider, _) {
        final accent = provider.accentColor;
        final bgColor = provider.pureAmoledBlack
            ? Colors.black
            : const Color(0xFF07070B);
        final cardColor = provider.pureAmoledBlack
            ? const Color(0xFF0D0D12)
            : const Color(0xFF13131D);

        final palette = [
          (const Color(0xFF8B5CF6), 'Violeta Stellio'),
          (const Color(0xFF06B6D4), 'Cian Eléctrico'),
          (const Color(0xFFF59E0B), 'Ámbar BlackPlayer'),
          (const Color(0xFF10B981), 'Esmeralda Audio'),
          (const Color(0xFFF43F5E), 'Rosa Carmesí'),
          (const Color(0xFF3B82F6), 'Azul Cobalto'),
          (const Color(0xFFF97316), 'Naranja Solar'),
          (const Color(0xFFA855F7), 'Púrpura Neón'),
        ];

        final durationFilters = [
          (0, 'Mostrar todos'),
          (5, '> 5 seg'),
          (15, '> 15 seg'),
          (30, '> 30 seg'),
          (60, '> 60 seg'),
        ];

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Configuración',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final maxW = constraints.maxWidth > 760
                  ? 760.0
                  : constraints.maxWidth;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxW),
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                    children: [
                      // --- SECCIÓN 1: APARIENCIA Y ESTILO ---
                      _buildSectionTitle(
                        icon: Icons.palette_rounded,
                        title: 'APARIENCIA Y REPRODUCTOR',
                        accent: accent,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile(
                              activeColor: accent,
                              secondary: Icon(
                                Icons.auto_awesome_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Colores dinámicos de la carátula',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Extrae los colores de la portada de cada canción y los aplica al reproductor e interfaz.',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              value: provider.useDynamicColors,
                              onChanged: provider.setUseDynamicColors,
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Color de acento base / manual',
                                    style: TextStyle(
                                      color: Colors.grey.shade300,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      for (final item in palette)
                                        GestureDetector(
                                          onTap: () =>
                                              provider.setAccentColor(item.$1),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 250,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: item.$1.withValues(
                                                alpha: 0.16,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(24),
                                              border: Border.all(
                                                color:
                                                    provider.manualAccentColor ==
                                                        item.$1
                                                    ? item.$1
                                                    : Colors.transparent,
                                                width: 1.8,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                CircleAvatar(
                                                  radius: 7,
                                                  backgroundColor: item.$1,
                                                ),
                                                const SizedBox(width: 7),
                                                Text(
                                                  item.$2,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            SwitchListTile(
                              activeColor: accent,
                              secondary: Icon(
                                Icons.contrast_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Modo Negro Puro AMOLED',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Usa fondo #000000 puro para máximo contraste y ahorro de batería en pantallas AMOLED.',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              value: provider.pureAmoledBlack,
                              onChanged: provider.setPureAmoledBlack,
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Estilo de carátula en el reproductor',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _ShapeChoiceTile(
                                          label: 'Redondeada',
                                          icon: Icons.rounded_corner_rounded,
                                          selected:
                                              provider.artworkShape ==
                                              ArtworkShapeOption.rounded,
                                          accent: accent,
                                          onTap: () => provider.setArtworkShape(
                                            ArtworkShapeOption.rounded,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ShapeChoiceTile(
                                          label: 'Vinilo Giratorio',
                                          icon: Icons.album_rounded,
                                          selected:
                                              provider.artworkShape ==
                                              ArtworkShapeOption.vinyl,
                                          accent: accent,
                                          onTap: () => provider.setArtworkShape(
                                            ArtworkShapeOption.vinyl,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ShapeChoiceTile(
                                          label: 'Clásica',
                                          icon: Icons.crop_square_rounded,
                                          selected:
                                              provider.artworkShape ==
                                              ArtworkShapeOption.square,
                                          accent: accent,
                                          onTap: () => provider.setArtworkShape(
                                            ArtworkShapeOption.square,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            SwitchListTile(
                              activeColor: accent,
                              secondary: Icon(
                                Icons.graphic_eq_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Mostrar visualizador de ondas',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Muestra las barras de espectro animadas debajo de la portada.',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              value: provider.showWaveVisualizer,
                              onChanged: provider.setShowWaveVisualizer,
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            SwitchListTile(
                              activeColor: accent,
                              secondary: Icon(
                                Icons.high_quality_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Insignia de formato y tamaño (MP3 / MB)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Muestra la etiqueta técnica de audio en la parte superior del reproductor.',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              value: provider.showAudioBadge,
                              onChanged: provider.setShowAudioBadge,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // --- SECCIÓN 2: NOTIFICACIÓN Y PANTALLA DE BLOQUEO ---
                      _buildSectionTitle(
                        icon: Icons.notifications_active_rounded,
                        title: 'NOTIFICACIÓN Y PANTALLA DE BLOQUEO',
                        accent: accent,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: SwitchListTile(
                          activeColor: accent,
                          secondary: Icon(
                            Icons.lock_person_rounded,
                            color: accent,
                          ),
                          title: const Text(
                            'Controles en Notificación y Bloqueo',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            'Muestra la canción actual, carátula, barra de progreso y botones en la barra de estado y pantalla de bloqueo.',
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12.2,
                            ),
                          ),
                          value: provider.showNotificationControls,
                          onChanged: provider.setShowNotificationControls,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // --- SECCIÓN 3: AUDIO Y REPRODUCCIÓN ---
                      _buildSectionTitle(
                        icon: Icons.headphones_rounded,
                        title: 'AUDIO Y COMPORTAMIENTO',
                        accent: accent,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              leading: Icon(
                                Icons.equalizer_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Ecualizador DSP de 5 Bandas y Efectos',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                provider.eqEnabled
                                    ? 'Activo • Preset: ${provider.eqPresetName}'
                                    : 'Desactivado • Toca para configurar graves y 3D',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white54,
                              ),
                              onTap: () => showEqualizerModal(context),
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            SwitchListTile(
                              activeColor: accent,
                              secondary: Icon(
                                Icons.waves_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Fundido suave al reproducir (Smooth Fade-In)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Aumenta gradualmente el volumen al iniciar o reanudar una pista.',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              value: provider.smoothFadeTransition,
                              onChanged: provider.setSmoothFadeTransition,
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            SwitchListTile(
                              activeColor: accent,
                              secondary: Icon(
                                Icons.headset_off_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Pausar al desconectar audífonos',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Detiene la reproducción automáticamente si se desconecta el cable o Bluetooth.',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              value: provider.pauseOnHeadphonesUnplugged,
                              onChanged: provider.setPauseOnHeadphonesUnplugged,
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            SwitchListTile(
                              activeColor: accent,
                              secondary: Icon(
                                Icons.replay_rounded,
                                color: accent,
                              ),
                              title: const Text(
                                'Reiniciar pista al pulsar Anterior (> 3s)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Si la canción lleva más de 3 segundos, el botón Anterior vuelve al segundo 0:00.',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              value: provider.restartOnPrevious,
                              onChanged: provider.setRestartOnPrevious,
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Ocultar audios cortos o tonos de notificación',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Filtra notas de voz o tonos según su duración mínima:',
                                    style: TextStyle(
                                      color: Colors.grey.shade400,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final f in durationFilters)
                                        ChoiceChip(
                                          label: Text(f.$2),
                                          selected:
                                              provider.minSongDurationSeconds ==
                                              f.$1,
                                          selectedColor: accent,
                                          labelStyle: TextStyle(
                                            color:
                                                provider.minSongDurationSeconds ==
                                                    f.$1
                                                ? Colors.white
                                                : Colors.grey.shade300,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                          onSelected: (_) {
                                            provider.setMinSongDurationSeconds(
                                              f.$1,
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // --- SECCIÓN 4: BIBLIOTECA Y MANTENIMIENTO ---
                      _buildSectionTitle(
                        icon: Icons.folder_special_rounded,
                        title: 'BIBLIOTECA Y DATOS',
                        accent: accent,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              leading: Icon(Icons.sync_rounded, color: accent),
                              title: const Text(
                                'Volver a escanear música del teléfono',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Actualmente: ${provider.playlist.length} pistas • ${provider.albumsMap.length} álbumes',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white54,
                              ),
                              onTap: () async {
                                await provider.loadPlaylist();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: accent,
                                      content: Text(
                                        'Biblioteca actualizada: ${provider.playlist.length} pistas encontradas.',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            ListTile(
                              leading: const Icon(
                                Icons.history_rounded,
                                color: Colors.orangeAccent,
                              ),
                              title: const Text(
                                'Limpiar historial de reproducción reciente',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onTap: () {
                                provider.clearRecentlyPlayed();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Historial reciente limpiado',
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, color: Colors.white10),
                            ListTile(
                              leading: const Icon(
                                Icons.favorite_border_rounded,
                                color: Colors.redAccent,
                              ),
                              title: const Text(
                                'Vaciar lista de favoritos',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${provider.favoriteSongs.length} canciones marcadas como favoritas',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12.2,
                                ),
                              ),
                              onTap: () {
                                provider.clearFavorites();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Lista de favoritos reiniciada',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
    required Color accent,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: accent),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShapeChoiceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ShapeChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : Colors.white.withValues(alpha: 0.08),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? accent : Colors.grey.shade400,
              size: 22,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white : Colors.grey.shade400,
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
