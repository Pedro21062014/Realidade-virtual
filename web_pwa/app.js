// Realidade Virtual MR — Web & iPhone PWA
// Synchronized stereoscopic dual-eye UI + live rear camera passthrough + MediaPipe HandLandmarker

const BOOKMARKS = [
  { id: 'wiki', title: 'Wikipedia', url: 'https://pt.m.wikipedia.org/wiki/Realidade_virtual', icon: 'book' },
  { id: 'yt', title: 'YouTube VR', url: 'https://www.youtube.com/embed/jfKfPfyJRdk?autoplay=0', icon: 'play' },
  { id: 'maps', title: 'Mapa 3D', url: 'https://www.openstreetmap.org/export/embed.html?bbox=-46.70%2C-23.60%2C-46.58%2C-23.51&layer=mapnik', icon: 'map' },
  { id: 'home', title: 'Início', url: '', icon: 'grid' },
];

const state = {
  isStereo: true,
  ipd: 0,
  glassOpacity: 0.72,
  gyroEnabled: true,
  handEnabled: true,
  cameraActive: false,
  handDetected: false,
  handPinching: false,
  handPos: { x: 0.52, y: 0.52 },
  dwellProgress: 0,
  activeWindow: 1, // 0 = Jogos, 1 = Navegador, 2 = Ajustes
  expandedWindow: null, // null | 0 | 1 | 2
  gameMode: 'targets', // 'targets' | 'ttt'
  shooterScore: 0,
  shooterCombo: 0,
  targets: [
    { id: 1, x: 28, y: 34 },
    { id: 2, x: 64, y: 54 },
    { id: 3, x: 42, y: 74 },
  ],
  nextTargetId: 4,
  tttBoard: Array(9).fill(''),
  tttStatus: 'Sua vez (X)',
  tttGameOver: false,
  browserTitle: 'Início',
  browserUrl: '',
  headOffset: { x: 0, y: 0 },
  stageScrollY: 0,
};

let mediaStream = null;
let handLandmarker = null;
let isForceRotated = false;
let lastVideoTime = -1;
let lastClickTime = 0;
let stablePos = { x: 0.52, y: 0.52 };
let dwellStart = 0;
let hoveredEl = null;
let pinchStartPos = null;
let lastPinchPos = null;
let pinchDragged = false;
let pinchTargetEl = null;
let pinchWinIndex = null;

const stageEl = document.getElementById('mr-stage');
const leftEyeEl = stageEl.querySelector('[data-eye="left"]');
const rightEyeEl = stageEl.querySelector('[data-eye="right"]');
const launchOverlay = document.getElementById('launch-overlay');

function svgIcon(name, size = 12) {
  const common = `width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"`;
  switch (name) {
    case 'games':
      return `<svg ${common}><rect x="2" y="6" width="20" height="12" rx="4"/><path d="M6 12h4M8 10v4"/><circle cx="15" cy="11" r="1"/><circle cx="17" cy="13" r="1"/></svg>`;
    case 'globe':
      return `<svg ${common}><circle cx="12" cy="12" r="10"/><path d="M2 12h20M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>`;
    case 'tune':
      return `<svg ${common}><line x1="4" y1="7" x2="20" y2="7"/><circle cx="9" cy="7" r="2"/><line x1="4" y1="17" x2="20" y2="17"/><circle cx="15" cy="17" r="2"/></svg>`;
    case 'vr':
      return `<svg ${common}><rect x="2" y="6" width="20" height="12" rx="3"/><path d="M9.5 18c.6-1.6 1.5-2.5 2.5-2.5s1.9.9 2.5 2.5"/></svg>`;
    case 'expand':
      return `<svg ${common}><polyline points="15 3 21 3 21 9"/><polyline points="9 21 3 21 3 15"/><line x1="21" y1="3" x2="14" y2="10"/><line x1="3" y1="21" x2="10" y2="14"/></svg>`;
    case 'collapse':
      return `<svg ${common}><polyline points="4 14 10 14 10 20"/><polyline points="20 10 14 10 14 4"/><line x1="14" y1="10" x2="21" y2="3"/><line x1="3" y1="21" x2="10" y2="14"/></svg>`;
    case 'lock':
      return `<svg ${common}><rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>`;
    case 'external':
      return `<svg ${common}><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><polyline points="15 3 21 3 21 9"/><line x1="10" y1="14" x2="21" y2="3"/></svg>`;
    case 'refresh':
      return `<svg ${common}><polyline points="23 4 23 10 17 10"/><path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"/></svg>`;
    case 'book':
      return `<svg ${common}><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg>`;
    case 'play':
      return `<svg ${common}><polygon points="5 3 19 12 5 21 5 3"/></svg>`;
    case 'map':
      return `<svg ${common}><polygon points="1 6 1 22 8 18 16 22 23 18 23 2 16 6 8 2 1 6"/></svg>`;
    default:
      return `<svg ${common}><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/></svg>`;
  }
}

function buildEyeMarkup(eyeSide) {
  const eyeLabel = eyeSide === 'left' ? 'OLHO ESQ' : 'OLHO DIR';
  return `
    <video class="passthrough-video" data-role="video" playsinline muted autoplay></video>
    <div class="spatial-layer">
      <div class="top-pill">
        <span class="status-dot" data-role="hand-dot"></span>
        <span data-role="eye-label">${eyeLabel}</span>
        <span class="pill-sep"></span>
        <span class="pill-muted" data-role="cam-status">Passthrough</span>
      </div>

      <div class="windows-row" data-role="windows-row">
        <!-- Window 0: Jogos -->
        <div class="window-slot" data-win="0">
          <div class="window-frame">
            <div class="window-header" data-action="focus" data-win="0">
              ${svgIcon('games', 12)}
              <span class="window-title">Jogos</span>
              <button class="icon-btn" type="button" data-action="expand" data-win="0" title="Tela inteira">
                ${svgIcon('expand', 10)}
              </button>
            </div>
            <div class="window-body">
              <div class="segmented">
                <button class="seg-btn" type="button" data-action="game-mode" data-mode="targets">Alvos</button>
                <button class="seg-btn" type="button" data-action="game-mode" data-mode="ttt">Velha</button>
              </div>
              <div class="game-meta" data-role="game-meta"></div>
              <div class="target-arena" data-role="target-arena"></div>
              <div class="ttt-grid" data-role="ttt-grid" style="display:none"></div>
            </div>
          </div>
          <div class="window-handle"></div>
        </div>

        <!-- Window 1: Navegador -->
        <div class="window-slot" data-win="1">
          <div class="window-frame">
            <div class="window-header" data-action="focus" data-win="1">
              ${svgIcon('globe', 12)}
              <span class="window-title">Navegador</span>
              <button class="icon-btn" type="button" data-action="expand" data-win="1" title="Tela inteira">
                ${svgIcon('expand', 10)}
              </button>
            </div>
            <div class="window-body">
              <form class="url-bar" data-role="url-form">
                ${svgIcon('lock', 9)}
                <input class="url-input" data-role="url-input" type="text" placeholder="Digite um site (ex: wikipedia.org)" autocomplete="off" />
                <button class="icon-btn" type="button" data-action="open-external" title="Abrir em nova aba">
                  ${svgIcon('external', 9)}
                </button>
              </form>
              <div class="browser-surface" data-role="browser-surface"></div>
            </div>
          </div>
          <div class="window-handle"></div>
        </div>

        <!-- Window 2: Ajustes -->
        <div class="window-slot" data-win="2">
          <div class="window-frame">
            <div class="window-header" data-action="focus" data-win="2">
              ${svgIcon('tune', 12)}
              <span class="window-title">Ajustes</span>
              <button class="icon-btn" type="button" data-action="expand" data-win="2" title="Tela inteira">
                ${svgIcon('expand', 10)}
              </button>
            </div>
            <div class="window-body">
              <button class="setting-row" type="button" data-action="toggle-stereo">
                <span>Modo Estéreo</span>
                <span class="setting-pill" data-role="pill-stereo">2 Olhos</span>
              </button>
              <button class="setting-row" type="button" data-action="toggle-hand">
                <span>Gestos da Mão</span>
                <span class="setting-pill" data-role="pill-hand">Ativo</span>
              </button>
              <button class="setting-row" type="button" data-action="toggle-gyro">
                <span>Giroscópio</span>
                <span class="setting-pill" data-role="pill-gyro">Ativo</span>
              </button>

              <div class="slider-group">
                <div class="slider-header">
                  <span>Alinhamento IPD</span>
                  <span data-role="ipd-val">0 px</span>
                </div>
                <input class="mr-slider" data-role="ipd-slider" type="range" min="-20" max="20" step="1" value="0" />
              </div>

              <div class="slider-group">
                <div class="slider-header">
                  <span>Vidro</span>
                  <span data-role="glass-val">72%</span>
                </div>
                <input class="mr-slider" data-role="glass-slider" type="range" min="40" max="94" step="2" value="72" />
              </div>

              <button class="recenter-btn" type="button" data-action="recenter">
                Centralizar visão
              </button>
            </div>
          </div>
          <div class="window-handle"></div>
        </div>
      </div>

      <nav class="bottom-dock" aria-label="Dock espacial">
        <button class="dock-btn" type="button" data-action="focus" data-win="0">${svgIcon('games', 11)}<span>Jogos</span></button>
        <button class="dock-btn" type="button" data-action="focus" data-win="1">${svgIcon('globe', 11)}<span>Navegador</span></button>
        <button class="dock-btn" type="button" data-action="focus" data-win="2">${svgIcon('tune', 11)}<span>Ajustes</span></button>
        <span class="dock-sep"></span>
        <button class="dock-btn" type="button" data-action="toggle-stereo" data-role="dock-stereo">${svgIcon('vr', 11)}<span>2 Olhos</span></button>
        <button class="dock-btn" type="button" data-action="toggle-fullscreen" data-role="dock-fs">${svgIcon('expand', 10)}<span>Tela</span></button>
      </nav>
    </div>

    <div class="hand-cursor" data-role="hand-cursor" aria-hidden="true">
      <svg viewBox="0 0 28 28">
        <circle class="cursor-ring" cx="14" cy="14" r="10" />
        <circle class="cursor-dwell" data-role="cursor-dwell" cx="14" cy="14" r="10" />
        <circle class="cursor-dot" cx="14" cy="14" r="2.3" />
      </svg>
    </div>
    <div class="eye-vignette" aria-hidden="true"></div>
  `;
}

function initEyes() {
  leftEyeEl.innerHTML = buildEyeMarkup('left');
  rightEyeEl.innerHTML = buildEyeMarkup('right');
  [leftEyeEl, rightEyeEl].forEach(bindEyeEvents);
  syncAll();
}

function bindEyeEvents(eye) {
  eye.addEventListener('click', (e) => {
    const btn = e.target.closest('[data-action]');
    if (!btn) return;
    const action = btn.dataset.action;

    if (action === 'focus') {
      const win = Number(btn.dataset.win);
      state.activeWindow = win;
      if (state.expandedWindow !== null) state.expandedWindow = win;
      syncAll();
    } else if (action === 'expand') {
      e.stopPropagation();
      const win = Number(btn.dataset.win);
      state.expandedWindow = state.expandedWindow === win ? null : win;
      state.activeWindow = win;
      syncAll();
    } else if (action === 'game-mode') {
      state.gameMode = btn.dataset.mode;
      state.activeWindow = 0;
      syncAll();
    } else if (action === 'hit-target') {
      hitTarget(Number(btn.dataset.id));
    } else if (action === 'ttt-cell') {
      playTicTacToe(Number(btn.dataset.cell));
    } else if (action === 'ttt-reset') {
      resetTicTacToe();
    } else if (action === 'bookmark') {
      openSite(btn.dataset.title, btn.dataset.url);
    } else if (action === 'open-external') {
      const url = state.browserUrl || 'https://www.google.com';
      window.open(url, '_blank', 'noopener,noreferrer');
    } else if (action === 'toggle-stereo') {
      state.isStereo = !state.isStereo;
      syncAll();
    } else if (action === 'toggle-fullscreen') {
      toggleBrowserFullscreen();
    } else if (action === 'toggle-hand') {
      state.handEnabled = !state.handEnabled;
      syncAll();
    } else if (action === 'toggle-gyro') {
      state.gyroEnabled = !state.gyroEnabled;
      if (!state.gyroEnabled) state.headOffset = { x: 0, y: 0 };
      syncAll();
    } else if (action === 'recenter') {
      state.headOffset = { x: 0, y: 0 };
      state.stageScrollY = 0;
      updateParallaxVars();
    }
  });

  const ipdSlider = eye.querySelector('[data-role="ipd-slider"]');
  ipdSlider.addEventListener('input', (e) => {
    state.ipd = Number(e.target.value);
    syncAll();
  });

  const glassSlider = eye.querySelector('[data-role="glass-slider"]');
  glassSlider.addEventListener('input', (e) => {
    state.glassOpacity = Number(e.target.value) / 100;
    syncAll();
  });

  const urlForm = eye.querySelector('[data-role="url-form"]');
  urlForm.addEventListener('submit', (e) => {
    e.preventDefault();
    const input = eye.querySelector('[data-role="url-input"]');
    let raw = input.value.trim();
    if (!raw) {
      openSite('Início', '');
      return;
    }
    if (!/^https?:\/\//i.test(raw)) raw = 'https://' + raw;
    openSite(raw.replace(/^https?:\/\//i, '').split('/')[0], raw);
  });
}

function hitTarget(id) {
  const idx = state.targets.findIndex((t) => t.id === id);
  if (idx === -1) return;
  state.shooterScore += 10 + state.shooterCombo * 2;
  state.shooterCombo += 1;
  state.targets[idx] = {
    id: state.nextTargetId++,
    x: 18 + Math.random() * 64,
    y: 20 + Math.random() * 60,
  };
  syncAll();
}

function playTicTacToe(cell) {
  if (state.tttGameOver || state.tttBoard[cell]) return;
  state.tttBoard[cell] = 'X';
  if (checkWinner('X')) {
    state.tttStatus = 'Você venceu!';
    state.tttGameOver = true;
    syncAll();
    return;
  }
  if (!state.tttBoard.includes('')) {
    state.tttStatus = 'Empate!';
    state.tttGameOver = true;
    syncAll();
    return;
  }
  const empty = state.tttBoard
    .map((v, i) => (v ? -1 : i))
    .filter((i) => i !== -1);
  if (empty.length) {
    const pick = empty.includes(4) ? 4 : empty[Math.floor(Math.random() * empty.length)];
    state.tttBoard[pick] = 'O';
    if (checkWinner('O')) {
      state.tttStatus = 'IA venceu!';
      state.tttGameOver = true;
    } else if (!state.tttBoard.includes('')) {
      state.tttStatus = 'Empate!';
      state.tttGameOver = true;
    }
  }
  syncAll();
}

function resetTicTacToe() {
  state.tttBoard = Array(9).fill('');
  state.tttStatus = 'Sua vez (X)';
  state.tttGameOver = false;
  syncAll();
}

function checkWinner(mark) {
  const lines = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8],
    [0, 3, 6], [1, 4, 7], [2, 5, 8],
    [0, 4, 8], [2, 4, 6],
  ];
  return lines.some(([a, b, c]) =>
    state.tttBoard[a] === mark && state.tttBoard[b] === mark && state.tttBoard[c] === mark
  );
}

function openSite(title, url) {
  state.browserTitle = title;
  state.browserUrl = url;
  state.activeWindow = 1;
  syncAll();
}

function updateParallaxVars() {
  document.documentElement.style.setProperty('--ipd-offset', `${state.ipd}px`);
  document.documentElement.style.setProperty('--glass-opacity', `${state.glassOpacity}`);
  document.documentElement.style.setProperty('--head-x', `${state.headOffset.x}px`);
  document.documentElement.style.setProperty('--head-y', `${state.headOffset.y + state.stageScrollY}px`);
}

function syncAll() {
  stageEl.classList.toggle('mono-mode', !state.isStereo);
  updateParallaxVars();

  [leftEyeEl, rightEyeEl].forEach((eye) => {
    const isLeft = eye.dataset.eye === 'left';
    eye.querySelector('[data-role="eye-label"]').textContent = state.isStereo
      ? (isLeft ? 'OLHO ESQ' : 'OLHO DIR')
      : 'TELA ÚNICA';
    eye.querySelector('[data-role="cam-status"]').textContent = state.cameraActive
      ? 'Câmera ativa'
      : 'Passthrough';

    const dot = eye.querySelector('[data-role="hand-dot"]');
    dot.classList.toggle('hand-on', state.handDetected);

    // Windows focus & fullscreen state
    const row = eye.querySelector('[data-role="windows-row"]');
    row.classList.toggle('has-expanded', state.expandedWindow !== null);
    eye.querySelectorAll('.window-slot').forEach((slot) => {
      const idx = Number(slot.dataset.win);
      slot.classList.toggle('active', state.activeWindow === idx);
      slot.classList.toggle('expanded', state.expandedWindow === idx);
      const expBtn = slot.querySelector('[data-action="expand"]');
      const isExp = state.expandedWindow === idx;
      expBtn.classList.toggle('active', isExp);
      expBtn.innerHTML = svgIcon(isExp ? 'collapse' : 'expand', 10);
    });

    // Games window
    eye.querySelectorAll('[data-action="game-mode"]').forEach((b) => {
      b.classList.toggle('active', b.dataset.mode === state.gameMode);
    });
    const meta = eye.querySelector('[data-role="game-meta"]');
    const arena = eye.querySelector('[data-role="target-arena"]');
    const ttt = eye.querySelector('[data-role="ttt-grid"]');

    if (state.gameMode === 'targets') {
      meta.innerHTML = `<span>PONTOS <strong>${state.shooterScore}</strong></span><span>x${state.shooterCombo}</span>`;
      arena.style.display = 'block';
      ttt.style.display = 'none';
      arena.innerHTML = state.targets
        .map((t) => `<button type="button" class="target-orb" data-action="hit-target" data-id="${t.id}" style="left:${t.x}%;top:${t.y}%"></button>`)
        .join('');
    } else {
      meta.innerHTML = `<span>${state.tttStatus}</span><button type="button" class="icon-btn" data-action="ttt-reset" title="Reiniciar">${svgIcon('refresh', 10)}</button>`;
      arena.style.display = 'none';
      ttt.style.display = 'grid';
      ttt.innerHTML = state.tttBoard
        .map((mark, i) => `<button type="button" class="ttt-cell ${mark === 'O' ? 'mark-o' : ''}" data-action="ttt-cell" data-cell="${i}">${mark}</button>`)
        .join('');
    }

    // Browser window (preserve iframe if same URL)
    const urlInput = eye.querySelector('[data-role="url-input"]');
    if (document.activeElement !== urlInput) {
      urlInput.value = state.browserUrl ? state.browserUrl.replace(/^https?:\/\//i, '') : 'início';
    }
    const surface = eye.querySelector('[data-role="browser-surface"]');
    if (!state.browserUrl) {
      if (surface.dataset.renderedUrl !== '__home__') {
        surface.dataset.renderedUrl = '__home__';
        surface.innerHTML = `
          <div class="browser-home">
            <div class="browser-home-title">Navegador Espacial</div>
            <div class="browser-home-sub">Acesso rápido otimizado para VR</div>
            <div class="bookmarks-grid">
              ${BOOKMARKS.map((b) => `
                <button type="button" class="bookmark-card" data-action="bookmark" data-title="${b.title}" data-url="${b.url}">
                  ${svgIcon(b.icon, 11)}<span>${b.title}</span>
                </button>
              `).join('')}
            </div>
          </div>
        `;
      }
    } else if (surface.dataset.renderedUrl !== state.browserUrl) {
      surface.dataset.renderedUrl = state.browserUrl;
      surface.innerHTML = `<iframe class="browser-iframe" src="${state.browserUrl}" title="${state.browserTitle}" allow="fullscreen; autoplay"></iframe>`;
    }

    // Settings window
    const pillStereo = eye.querySelector('[data-role="pill-stereo"]');
    pillStereo.textContent = state.isStereo ? '2 Olhos' : '1 Tela';
    pillStereo.classList.toggle('on', state.isStereo);

    const pillHand = eye.querySelector('[data-role="pill-hand"]');
    pillHand.textContent = state.handEnabled ? 'Ativo' : 'Pausado';
    pillHand.classList.toggle('on', state.handEnabled);

    const pillGyro = eye.querySelector('[data-role="pill-gyro"]');
    pillGyro.textContent = state.gyroEnabled ? 'Ativo' : 'Off';
    pillGyro.classList.toggle('on', state.gyroEnabled);

    eye.querySelector('[data-role="ipd-val"]').textContent = `${state.ipd} px`;
    eye.querySelector('[data-role="ipd-slider"]').value = String(state.ipd);

    const glassPct = Math.round(state.glassOpacity * 100);
    eye.querySelector('[data-role="glass-val"]').textContent = `${glassPct}%`;
    eye.querySelector('[data-role="glass-slider"]').value = String(glassPct);

    // Dock
    eye.querySelectorAll('.dock-btn[data-win]').forEach((b) => {
      b.classList.toggle('active', Number(b.dataset.win) === state.activeWindow);
    });
    const dockStereo = eye.querySelector('[data-role="dock-stereo"]');
    dockStereo.classList.toggle('active', state.isStereo);
    dockStereo.querySelector('span').textContent = state.isStereo ? '2 Olhos' : '1 Tela';
  });

  syncCursors();
}

function syncCursors() {
  const dashOffset = 62.83 * (1 - state.dwellProgress);
  [leftEyeEl, rightEyeEl].forEach((eye) => {
    const cursor = eye.querySelector('[data-role="hand-cursor"]');
    const dwell = eye.querySelector('[data-role="cursor-dwell"]');
    cursor.classList.toggle('visible', state.handEnabled && state.handDetected);
    cursor.classList.toggle('pinching', state.handPinching);
    cursor.style.left = `${state.handPos.x * 100}%`;
    cursor.style.top = `${state.handPos.y * 100}%`;
    dwell.style.strokeDashoffset = `${dashOffset}`;
  });
}

function updateForcedLandscape() {
  const portrait = window.innerHeight > window.innerWidth;
  isForceRotated = portrait;
  stageEl.classList.toggle('force-landscape', portrait);
}

window.addEventListener('resize', updateForcedLandscape);
window.addEventListener('orientationchange', updateForcedLandscape);

function getScreenPointForHand() {
  const rect = leftEyeEl.getBoundingClientRect();
  if (isForceRotated) {
    // Stage is rotated 90deg clockwise inside portrait viewport:
    // stage X runs top->bottom (screen Y), stage Y runs right->left (screen X).
    return {
      clientX: rect.left + (1 - state.handPos.y) * rect.width,
      clientY: rect.top + state.handPos.x * rect.height,
    };
  }
  return {
    clientX: rect.left + state.handPos.x * rect.width,
    clientY: rect.top + state.handPos.y * rect.height,
  };
}

function getInteractiveAtHand() {
  const { clientX, clientY } = getScreenPointForHand();
  const el = document.elementFromPoint(clientX, clientY);
  if (!el) return null;
  return el.closest('button, input[type="range"], [data-action]');
}

function updateSpatialHover(nextEl) {
  if (hoveredEl === nextEl) return;
  if (hoveredEl) hoveredEl.classList.remove('spatial-hover');
  hoveredEl = nextEl;
  if (hoveredEl) hoveredEl.classList.add('spatial-hover');
}

function triggerSpatialClick(targetEl) {
  const el = targetEl || getInteractiveAtHand();
  if (!el) return false;
  el.classList.add('spatial-click-flash');
  setTimeout(() => el.classList.remove('spatial-click-flash'), 160);
  if (el.tagName === 'INPUT' && el.type === 'range') {
    el.focus();
  } else {
    el.click();
  }
  return true;
}

function applyPinchDrag(dx, dy) {
  // 1. If pinching a range slider, scrub it horizontally
  if (pinchTargetEl && pinchTargetEl.tagName === 'INPUT' && pinchTargetEl.type === 'range') {
    const min = Number(pinchTargetEl.min);
    const max = Number(pinchTargetEl.max);
    const current = Number(pinchTargetEl.value);
    const next = Math.max(min, Math.min(max, current + dx * (max - min) * 1.8));
    pinchTargetEl.value = String(Math.round(next));
    pinchTargetEl.dispatchEvent(new Event('input', { bubbles: true }));
    return;
  }

  // 2. Scroll the active window body in both eyes AND smoothly shift vertical stage offset
  let scrolledInternally = false;
  if (pinchWinIndex !== null) {
    const bodies = [
      leftEyeEl.querySelector(`.window-slot[data-win="${pinchWinIndex}"] .window-body`),
      rightEyeEl.querySelector(`.window-slot[data-win="${pinchWinIndex}"] .window-body`),
    ];
    for (const body of bodies) {
      if (body && body.scrollHeight > body.clientHeight + 4) {
        const before = body.scrollTop;
        body.scrollTop -= dy * 480;
        if (Math.abs(body.scrollTop - before) > 0.5) scrolledInternally = true;
      }
    }
  }

  // Always allow lowering/raising the floating spatial windows when dragging vertically
  if (!scrolledInternally) {
    state.stageScrollY = Math.max(-130, Math.min(130, state.stageScrollY + dy * 360));
    updateParallaxVars();
  }
}

async function startCameraAndTracking() {
  try {
    mediaStream = await navigator.mediaDevices.getUserMedia({
      video: {
        facingMode: { ideal: 'environment' },
        width: { ideal: 1920 },
        height: { ideal: 1080 },
      },
      audio: false,
    });

    const videos = [
      leftEyeEl.querySelector('[data-role="video"]'),
      rightEyeEl.querySelector('[data-role="video"]'),
    ];
    for (const v of videos) {
      v.srcObject = mediaStream;
      await v.play().catch(() => {});
      v.classList.add('active');
    }
    state.cameraActive = true;
    syncAll();

    initMediaPipeHands(videos[0]);
  } catch (err) {
    console.warn('Câmera indisponível, seguindo em modo prévia:', err);
    state.cameraActive = false;
    syncAll();
  }
}

async function initMediaPipeHands(videoEl) {
  try {
    const vision = await import('https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/vision_bundle.mjs');
    const fileset = await vision.FilesetResolver.forVisionTasks(
      'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/wasm'
    );
    const modelUrl =
      'https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task';
    try {
      handLandmarker = await vision.HandLandmarker.createFromOptions(fileset, {
        baseOptions: { modelAssetPath: modelUrl, delegate: 'GPU' },
        runningMode: 'VIDEO',
        numHands: 1,
      });
    } catch (_) {
      // Fallback to CPU delegate for older iOS Safari WebGL contexts
      handLandmarker = await vision.HandLandmarker.createFromOptions(fileset, {
        baseOptions: { modelAssetPath: modelUrl, delegate: 'CPU' },
        runningMode: 'VIDEO',
        numHands: 1,
      });
    }
    requestAnimationFrame(() => handLoop(videoEl));
  } catch (err) {
    console.warn('MediaPipe Hands não pôde ser carregado:', err);
  }
}

function handLoop(videoEl) {
  if (handLandmarker && state.handEnabled && videoEl.readyState >= 2) {
    const now = performance.now();
    if (videoEl.currentTime !== lastVideoTime) {
      lastVideoTime = videoEl.currentTime;
      const result = handLandmarker.detectForVideo(videoEl, now);
      if (result.landmarks && result.landmarks.length > 0) {
        const lm = result.landmarks[0];
        const indexTip = lm[8];
        const thumbTip = lm[4];

        // Map landmark coordinates cleanly into stage space (accounting for forced portrait rotation)
        const rawX = isForceRotated ? indexTip.y : indexTip.x;
        const rawY = isForceRotated ? (1 - indexTip.x) : indexTip.y;

        const alpha = 0.36;
        state.handPos.x = Math.max(0.03, Math.min(0.97, state.handPos.x * (1 - alpha) + rawX * alpha));
        state.handPos.y = Math.max(0.04, Math.min(0.96, state.handPos.y * (1 - alpha) + rawY * alpha));
        state.handDetected = true;

        const currentTarget = getInteractiveAtHand();
        updateSpatialHover(currentTarget);

        // Thumb-index pinch with hysteresis (0.075 engage, 0.095 release)
        const pinchDist = Math.hypot(indexTip.x - thumbTip.x, indexTip.y - thumbTip.y);
        const isPinching = state.handPinching ? pinchDist < 0.095 : pinchDist < 0.075;

        if (isPinching && !state.handPinching) {
          // Pinch started
          pinchStartPos = { ...state.handPos };
          lastPinchPos = { ...state.handPos };
          pinchDragged = false;
          pinchTargetEl = currentTarget;
          const slot = currentTarget ? currentTarget.closest('.window-slot') : null;
          pinchWinIndex = slot ? Number(slot.dataset.win) : state.activeWindow;
          dwellStart = 0;
          state.dwellProgress = 0;
        } else if (isPinching && state.handPinching && lastPinchPos) {
          // Pinch held -> check for drag (scroll / lower / scrub slider)
          const totalMove = Math.hypot(
            state.handPos.x - pinchStartPos.x,
            state.handPos.y - pinchStartPos.y
          );
          if (totalMove > 0.022) {
            pinchDragged = true;
            const dx = state.handPos.x - lastPinchPos.x;
            const dy = state.handPos.y - lastPinchPos.y;
            applyPinchDrag(dx, dy);
          }
          lastPinchPos = { ...state.handPos };
        } else if (!isPinching && state.handPinching) {
          // Pinch released -> quick pinch triggers click if not dragged
          if (!pinchDragged && now - lastClickTime > 400) {
            lastClickTime = now;
            triggerSpatialClick(pinchTargetEl);
          }
          pinchStartPos = null;
          lastPinchPos = null;
          pinchTargetEl = null;
          pinchWinIndex = null;
          pinchDragged = false;
        }
        state.handPinching = isPinching;

        // Reliable element-locked Dwell-to-Click (750ms) when not pinching
        if (!isPinching && now - lastClickTime > 850) {
          const moveDist = Math.hypot(state.handPos.x - stablePos.x, state.handPos.y - stablePos.y);
          const lockedOnSameButton = Boolean(currentTarget && currentTarget === hoveredEl);
          if (lockedOnSameButton || moveDist < 0.068) {
            if (!dwellStart) dwellStart = now;
            const elapsed = now - dwellStart;
            state.dwellProgress = Math.min(elapsed / 750, 1);
            if (elapsed >= 750) {
              dwellStart = 0;
              state.dwellProgress = 0;
              lastClickTime = now;
              triggerSpatialClick(currentTarget);
            }
          } else {
            stablePos = { ...state.handPos };
            dwellStart = 0;
            state.dwellProgress = 0;
          }
        } else if (!isPinching) {
          dwellStart = 0;
          state.dwellProgress = 0;
        }
      } else {
        state.handDetected = false;
        state.handPinching = false;
        state.dwellProgress = 0;
        dwellStart = 0;
        updateSpatialHover(null);
      }
      syncCursors();
    }
  }
  requestAnimationFrame(() => handLoop(videoEl));
}

async function startGyroscope() {
  try {
    if (
      typeof DeviceOrientationEvent !== 'undefined' &&
      typeof DeviceOrientationEvent.requestPermission === 'function'
    ) {
      await DeviceOrientationEvent.requestPermission();
    }
    window.addEventListener('deviceorientation', (e) => {
      if (!state.gyroEnabled || e.gamma == null || e.beta == null) return;
      state.headOffset.x = Math.max(-16, Math.min(16, (e.gamma || 0) * 0.25));
      state.headOffset.y = Math.max(-12, Math.min(12, ((e.beta || 0) - 45) * 0.18));
      updateParallaxVars();
    });
  } catch (_) {
    // Gyroscope optional
  }
}

function requestBrowserFullscreen() {
  const el = document.documentElement;
  if (el.requestFullscreen) {
    el.requestFullscreen().catch(() => {});
  } else if (el.webkitRequestFullscreen) {
    el.webkitRequestFullscreen();
  }
}

function toggleBrowserFullscreen() {
  if (document.fullscreenElement || document.webkitFullscreenElement) {
    if (document.exitFullscreen) document.exitFullscreen().catch(() => {});
    else if (document.webkitExitFullscreen) document.webkitExitFullscreen();
  } else {
    requestBrowserFullscreen();
  }
}

document.getElementById('btn-start-mr').addEventListener('click', async () => {
  launchOverlay.classList.add('hidden');
  updateForcedLandscape();
  requestBrowserFullscreen();
  if (screen.orientation && screen.orientation.lock) {
    screen.orientation.lock('landscape').catch(() => {});
  }
  await startGyroscope();
  await startCameraAndTracking();
});

document.getElementById('btn-start-preview').addEventListener('click', () => {
  launchOverlay.classList.add('hidden');
  updateForcedLandscape();
  requestBrowserFullscreen();
  if (screen.orientation && screen.orientation.lock) {
    screen.orientation.lock('landscape').catch(() => {});
  }
  state.handDetected = true;
  state.dwellProgress = 0.62;
  syncAll();
});

updateForcedLandscape();
initEyes();
