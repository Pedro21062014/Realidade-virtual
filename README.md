# Realidade Virtual MR

[![Abrir no iPhone / Web](https://img.shields.io/badge/Abrir%20no%20iPhone%20%2F%20Web-GitHub%20Pages-000000?logo=safari&logoColor=white)](https://pedro21062014.github.io/Realidade-virtual/)
[![Build & Release APK/IPA](https://github.com/Pedro21062014/Realidade-virtual/actions/workflows/build.yml/badge.svg)](https://github.com/Pedro21062014/Realidade-virtual/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/Pedro21062014/Realidade-virtual?label=Download%20APK%20%2F%20IPA&color=111827)](https://github.com/Pedro21062014/Realidade-virtual/releases/latest)
[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](https://flutter.dev)

Aplicativo e **Web App (PWA)** de **Realidade Mista (MR)** para transformar qualquer iPhone ou Android em um headset estilo *Meta Quest / visionOS* usando óculos VR de celular (Google Cardboard, VR Box e compatíveis).

> **No iPhone (sem instalar IPA):** abra direto no Safari em **[pedro21062014.github.io/Realidade-virtual](https://pedro21062014.github.io/Realidade-virtual/)** e toque em *Compartilhar → Adicionar à Tela de Início* para rodar em tela cheia com câmera traseira + **MediaPipe Hands**.

O app usa a **câmera traseira ao vivo como fundo (passthrough)** em visão estereoscópica dividida para os dois olhos, exibe **três janelas flutuantes minimalistas em vidro fosco** (com opção de **Tela Inteira**) e reconhece os **movimentos da mão** pela câmera para clicar em jogos, sites e controles.

---

## Prévia da Interface

### Modo 3 Janelas Flutuantes (Visão Estéreo — 2 Olhos)
![Prévia — Modo 3 Janelas](docs/screenshots/preview-3-janelas.png)

### Modo Tela Inteira (Janela Expandida)
![Prévia — Modo Tela Inteira](docs/screenshots/preview-tela-inteira.png)

> *Nas capturas acima, o fundo cinza neutro simula o ambiente por ser gerado sem câmera física; no celular, o vídeo ao vivo da câmera traseira entra automaticamente atrás das janelas translúcidas.*

---

## Principais Recursos

- **Visão Estereoscópica (2 Olhos):** tela dividida lado a lado (`OLHO ESQ` | `OLHO DIR`) com ajuste de profundidade 3D (**IPD**), paralaxe pelo giroscópio e alternância rápida para tela única.
- **Passthrough com Câmera Real:** fundo ao vivo da câmera traseira em modo paisagem com janelas em vidro fosco (`BackdropFilter`) e opacidade ajustável.
- **3 Janelas Espaciais + Modo Tela Inteira:**
  - **Jogos:** *Caça-Alvos MR* e *Jogo da Velha* contra IA, jogáveis direto no ambiente espacial.
  - **Navegador:** barra de endereço, atalhos rápidos (Google, YouTube, Wikipedia, GitHub) e `WebView` real no Android e iOS.
  - **Ajustes:** controles rápidos de modo estéreo, gestos da mão, giroscópio, distância IPD, transparência do vidro e centralização da visão.
- **Rastreamento de Mão (Hand Tracking):** processamento em tempo real dos frames da câmera (`YUV420` / `BGRA8888`) com cursor sincronizado nos dois olhos e disparo de clique por **gesto de pinça** ou **foco contínuo (*dwell*)**.

---

## Download e Instalação (Android & iOS)

Os instaladores são compilados e publicados automaticamente pelo **GitHub Actions** na página de **[Releases](https://github.com/Pedro21062014/Realidade-virtual/releases/latest)**:

### Android (`.apk`)
1. Acesse a **[última Release](https://github.com/Pedro21062014/Realidade-virtual/releases/latest)** e baixe o arquivo `RealidadeVirtual-Android.apk`.
2. No celular, autorize a instalação de apps de fontes desconhecidas e abra o APK.
3. Ao abrir o app, aceite a permissão de **Câmera** e encaixe o celular nos óculos VR na horizontal.

### iOS / iPhone (`.ipa`)
1. Baixe o arquivo `RealidadeVirtual-iOS-unsigned.ipa` na **[última Release](https://github.com/Pedro21062014/Realidade-virtual/releases/latest)**.
2. Instale no iPhone usando **AltStore**, **Sideloadly** ou assine via Xcode com sua conta Apple Developer.

---

## Estrutura do Projeto

```text
lib/
├── main.dart                         # Inicialização em modo paisagem imersivo
├── models/
│   └── spatial_state.dart            # Estado compartilhado (estéreo, IPD, mão, janelas, jogos)
├── screens/
│   └── spatial_mr_screen.dart        # Orquestração da câmera, giroscópio, cliques e split-screen
├── services/
│   └── hand_tracker_service.dart     # Detecção de mão e gesto de pinça nos frames da câmera
└── widgets/
    ├── passthrough_eye_view.dart     # Viewport de cada olho, passthrough, dock e cursor espacial
    └── spatial_windows.dart          # Janelas flutuantes (Jogos, Navegador, Ajustes) e Tela Inteira
```

---

## Desenvolvimento Local

### Pré-requisitos
- Flutter SDK `3.50+` (Dart `3.14+`)
- Android Studio / Xcode (para rodar em dispositivo físico)

### Comandos úteis

```bash
# Instalar dependências
flutter pub get

# Análise estática e testes automatizados
flutter analyze
flutter test

# Executar no celular conectado
flutter run

# Gerar capturas de tela da interface (sem câmera física)
CAPTURE_PREVIEW=true flutter test --update-goldens test/preview_capture_test.dart
```

---

## CI/CD (GitHub Actions)

O workflow em [`.github/workflows/build.yml`](.github/workflows/build.yml) executa automaticamente em cada push na `main`:
1. **`Analyze & Test`** — valida `flutter analyze` e `flutter test`.
2. **`Build Android APK`** — gera o `RealidadeVirtual-Android.apk` (`compileSdk = 37`).
3. **`Build iOS IPA (Unsigned)`** — compila em `macos-latest` e empacota o `RealidadeVirtual-iOS-unsigned.ipa`.
4. **`Publish GitHub Release`** — publica uma nova Release automaticamente com o APK e o IPA anexados.
