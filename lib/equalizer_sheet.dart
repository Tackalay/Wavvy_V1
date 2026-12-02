// lib/equalizer_sheet.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/playlist_provider.dart';

void showEqualizerModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF101018),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const EqualizerSheet(),
  );
}

class EqualizerSheet extends StatelessWidget {
  const EqualizerSheet({super.key});

  static const List<String> _freqLabels = [
    '60 Hz',
    '230 Hz',
    '910 Hz',
    '3.6 kHz',
    '14 kHz',
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<PlaylistProvider>(
      builder: (context, provider, _) {
        final accent = provider.accentColor;
        final enabled = provider.eqEnabled;
        final bands = provider.eqBands;
        final presets = [
          ...PlaylistProvider.eqPresets.keys,
          if (provider.eqPresetName == 'Personalizado') 'Personalizado',
        ];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade700,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Encabezado + Switch de encendido
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.equalizer_rounded,
                          color: accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ecualizador y Efectos DSP',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '5 Bandas • Bass Boost • Virtualizador 3D',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        activeColor: accent,
                        value: enabled,
                        onChanged: provider.setEqEnabled,
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Selector de Presets
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: presets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final name = presets[index];
                        final isSelected = provider.eqPresetName == name;
                        return ChoiceChip(
                          label: Text(name),
                          selected: isSelected,
                          selectedColor: accent,
                          backgroundColor: Colors.white.withValues(alpha: 0.06),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.grey.shade300,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          onSelected: (_) {
                            if (name != 'Personalizado') {
                              provider.setEqPreset(name);
                            }
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 5 Bandas Verticales
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(5, (i) {
                        final gain = bands[i];
                        final db = (gain * 15).round();
                        final dbLabel = db > 0 ? '+$db dB' : '$db dB';

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              dbLabel,
                              style: TextStyle(
                                color: enabled ? accent : Colors.grey.shade500,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 148,
                              child: RotatedBox(
                                quarterTurns: 3,
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 5,
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7,
                                    ),
                                    activeTrackColor: enabled
                                        ? accent
                                        : Colors.grey.shade600,
                                    inactiveTrackColor: Colors.white.withValues(
                                      alpha: 0.12,
                                    ),
                                    thumbColor: Colors.white,
                                  ),
                                  child: Slider(
                                    value: gain,
                                    min: -1.0,
                                    max: 1.0,
                                    onChanged: (val) =>
                                        provider.setEqBandGain(i, val),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _freqLabels[i],
                              style: TextStyle(
                                color: Colors.grey.shade300,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Sliders de Bass Boost, Virtualizador 3D y Preamp
                  _buildEffectSlider(
                    context: context,
                    icon: Icons.speaker_rounded,
                    label: 'Refuerzo de Graves (Bass Boost)',
                    valueText: '${(provider.bassBoostStrength / 10).round()}%',
                    value: provider.bassBoostStrength.toDouble(),
                    max: 1000,
                    accent: accent,
                    onChanged: (v) => provider.setBassBoostStrength(v.round()),
                  ),
                  const SizedBox(height: 8),
                  _buildEffectSlider(
                    context: context,
                    icon: Icons.surround_sound_rounded,
                    label: 'Efecto Espacial 3D (Virtualizer)',
                    valueText:
                        '${(provider.virtualizerStrength / 10).round()}%',
                    value: provider.virtualizerStrength.toDouble(),
                    max: 1000,
                    accent: accent,
                    onChanged: (v) =>
                        provider.setVirtualizerStrength(v.round()),
                  ),
                  const SizedBox(height: 8),
                  _buildEffectSlider(
                    context: context,
                    icon: Icons.volume_up_rounded,
                    label: 'Ganancia / Volumen del Reproductor',
                    valueText: '${(provider.playerVolume * 100).round()}%',
                    value: provider.playerVolume,
                    min: 0.1,
                    max: 1.0,
                    accent: accent,
                    onChanged: provider.setPlayerVolume,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEffectSlider({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String valueText,
    required double value,
    double min = 0.0,
    required double max,
    required Color accent,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                valueText,
                style: TextStyle(
                  color: accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
              activeTrackColor: accent,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
              thumbColor: Colors.white,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
