# 🎵 Wavvy — Reproductor de Música Local en Flutter

**Wavvy** es una aplicación móvil de reproducción de música local construida con **Flutter**, **Dart** y un servicio multimedia nativo en **Kotlin (Android)**. Está diseñada con una estética oscura moderna, colores dinámicos basados en la carátula y herramientas avanzadas de audio como ecualizador de 5 bandas y efectos DSP.

---

## ✨ Características Principales

- **Interfaz Moderna y Personalizable:**
  - Pantalla de bienvenida animada con ondas sonoras (`WavvyIntroScreen`).
  - Extracción de **colores dinámicos** a partir de la carátula de la canción actual.
  - Paleta de acentos personalizables y modo **Negro AMOLED Puro**.
- **Ecualizador y Efectos DSP (`EqualizerSheet`):**
  - Ecualizador gráfico de **5 bandas** (`60 Hz`, `230 Hz`, `910 Hz`, `3.6 kHz`, `14 kHz`).
  - Controles de **Bass Boost** y **Virtualizador 3D**.
  - Presets integrados y perfil **Personalizado**.
- **Servicio Multimedia Nativo en Android (`WavvyMediaService.kt`):**
  - Integración con `MediaSession` y notificaciones de reproducción en primer plano.
  - Controles de reproducción (Anterior, Reproducir/Pausar, Siguiente) desde la barra de notificaciones y pantalla de bloqueo con metadatos y carátula.
- **Biblioteca y Configuración Avanzada:**
  - Escaneo de audio local del dispositivo mediante `on_audio_query`.
  - Filtros por duración mínima para ocultar audios cortos o notas de voz.
  - Gestión reactiva de estado y listas de reproducción con `Provider`.

---

## 🛠️ Tecnologías Utilizadas

- **Framework:** Flutter (Material 3) & Dart (`^3.8.1`)
- **Gestión de Estado:** `provider`
- **Motor de Audio:** `just_audio`, `audio_session`
- **Biblioteca Local y Permisos:** `on_audio_query`, `permission_handler`
- **Código Nativo Android:** Kotlin (`MediaSession`, `Foreground Service`, canales de notificación)

---

## 📂 Estructura del Proyecto

```text
wavvy/
├── lib/
│   ├── main.dart                        # Punto de entrada, tema dinámico e intro animada
│   ├── home.dart                        # Biblioteca principal y navegación
│   ├── player_page.dart                 # Pantalla del reproductor completo
│   ├── equalizer_sheet.dart             # Modal del ecualizador de 5 bandas y efectos DSP
│   ├── settings_page.dart               # Configuración de apariencia, tema AMOLED y filtros
│   └── providers/
│       └── playlist_provider.dart       # Lógica de reproducción, cola, ecualizador y preferencias
└── android/app/src/main/kotlin/com/example/wavvy/
    ├── MainActivity.kt                  # Puente MethodChannel entre Flutter y Android
    └── WavvyMediaService.kt             # Servicio nativo de reproducción y MediaSession
```

---

## 🚀 Cómo Ejecutar el Proyecto

1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/Tackalay/Wavvy_V1.git
   cd Wavvy_V1
   ```
2. **Instalar dependencias:**
   ```bash
   flutter pub get
   ```
3. **Ejecutar en un dispositivo o emulador Android:**
   ```bash
   flutter run
   ```

---

## 👤 Autor

Desarrollado por **Brayan** ([@Tackalay](https://github.com/Tackalay)).
