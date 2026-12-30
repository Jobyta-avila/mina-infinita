// Láminas de apoyo: storyboard con línea de tiempo y estados del componente.
const J = require('./rescate.js'), H = require('../../propuestas-hud/fuente/lib.js'), U = require('../../propuestas-mejoras/fuente/menu.js');
const { I, G, CREAM, MUT, ST, STD, SH, tx, ink, pg, pts, n1 } = H.kit, { btn } = U.kit, { rr, g, T, colors: C } = J, BG = '#231E31';
const head = (a, b) => tx(a, 40, 46, 40, '#FFE3A0', 'start') + tx(b, 40, 92, 21, MUT, 'start');

const SHOTS = [
  [.12, 'La jaula se abre', ['La jaula se rompe en la mina y el fondo', 'se oscurece con suavidad.'], 'Chispa que ya suena hoy'],
  [.5, 'Llega la tarjeta', ['Crece de 70 % a 100 % con un leve rebote.', 'Los rayos se encienden una sola vez.'], 'Descubrimiento'],
  [.8, 'Título: pop y bounce', ['0 → 116 % → 94 % → 103 % → 100 %.', 'Aparece "Saltar".'], ''],
  [1.38, 'Alguien se asoma', ['El topo saca la cabeza de la madriguera', 'y mira a los dos lados.'], ''],
  [1.75, 'Salto de felicidad', ['Se estira en el aire con las dos', 'manos arriba. La madriguera se cierra.'], ''],
  [2.12, 'Cae y celebra', ['Se aplasta al caer. Confeti, estrellas', 'y polvo salen en este mismo golpe.'], 'Melodía de logro'],
  [2.55, 'Saluda y agradece', ['Tres saludos con la mano.', 'El globo sale desde su boca.'], ''],
  [3.45, 'Premio y salida', ['Entra la mascota y su estado.', '"Saltar" se convierte en "¡Vamos!".'], ''],
];
function storyboard() {
  const W = 1920, HH = 1610, cw = 445, th = 325, k = cw / 1260; let s = rr(0, 0, W, HH, 0, BG) + head('Storyboard · Rescate del topo', '3,5 segundos. El texto y el premio quedan en pantalla al terminar.');
  SHOTS.forEach(([t, name, lines, snd], i) => {
    const x = 40 + (i % 4) * (cw + 20), y = 128 + Math.floor(i / 4) * 502, id = 'cel' + i;
    s += `<g id="Cuadro-${i + 1}"><clipPath id="${id}"><rect x="${x}" y="${y}" width="${cw}" height="${th}" rx="16"/></clipPath><g clip-path="url(#${id})">${g(`translate(${n1(x - 330 * k)},${n1(y - 88 * k)}) scale(${k.toFixed(4)})`, J.under('pc') + J.live('pc', t, J.pic, { key: 's' + i }))}</g>${rr(x, y, cw, th, 16, 'none', `stroke="${ST}" stroke-width="3"`)}`
      + rr(x + cw - 78, y + th + 12, 78, 32, 16, G) + tx(t.toFixed(1).replace('.', ',') + ' s', x + cw - 39, y + th + 28, 19, I) + tx(`${i + 1}. ${name}`, x, y + th + 28, 25, CREAM, 'start') + lines.map((l, j) => tx(l, x, y + th + 60 + j * 25, 18.5, MUT, 'start')).join('') + (snd ? tx('Sonido: ' + snd, x, y + th + 114, 18.5, '#8FEFE6', 'start') : '') + '</g>';
  });
  // línea de tiempo
  const y0 = 1150, x0 = 330, X = (t) => x0 + t * 290, row = 36, TR = [
    ['Jaula y fondo', [[0, .45, 'se abre']], 'Quad · Out', '#968CA8'], ['Rayos', [[.2, .9, 'se encienden']], 'Quad · Out', '#FFE3A0'], ['Tarjeta', [[...T.tarjeta, '']], 'Back · Out', G], ['Título', [[...T.titulo, 'pop']], 'Quad, 4 pasos', '#FF9A57'],
    ['Topo', [[...T.asoma, 'asoma'], [...T.salto, 'salta'], [2, 2.24, 'cae'], [...T.saludo, 'saluda']], 'Back · Quad · Sine', '#D98C62'], ['Confeti y estrellas', [[2, 3.5, 'cae y se apaga solo']], 'Quad · Out', '#F58D92'], ['Mensaje', [[...T.globo, '']], 'Back · Out', '#FFFFFF'],
    ['Premio y estado', [[2.6, 3.05, '']], 'Quad · Back', '#51D4CB'], ['Botón', [[.55, 3.1, 'Saltar'], [...T.boton, '']], 'Quad · Out', '#A79BC4'], ['Sonido', [[.25, 1.9, 'descubrimiento'], [2, 3.5, 'melodía']], '', '#8FEFE6']];
  s += `<g id="Linea-de-tiempo">` + tx('Línea de tiempo', 40, y0 - 14, 28, '#FFE3A0', 'start') + tx('Movimiento (TweenService)', 1440, y0 - 14, 21, MUT, 'start');
  for (let i = 0; i <= 7; i++) s += `<path d="M${X(i / 2)},${y0 + 14} V${y0 + 34 + TR.length * row}" stroke="${ST}" stroke-width="2"/>` + tx((i / 2).toFixed(1).replace('.', ','), X(i / 2), y0 - 2, 17, MUT);
  TR.forEach(([n, bars, e, c], i) => { const y = y0 + 24 + i * row; s += tx(n, 40, y + 14, 21, CREAM, 'start') + tx(e, 1440, y + 14, 19, MUT, 'start'); for (const [a, b, l] of bars) s += rr(X(a), y, X(b) - X(a), 28, 8, c, ink(2.5)) + (l ? tx(l, (X(a) + X(b)) / 2, y + 14, 16, I) : ''); });
  return J.open(W, HH, s + '</g>');
}
function parts() {
  const W = 1600, HH = 1010, S = J.live; let s = rr(0, 0, W, HH, 0, BG) + head('Estados y piezas', 'La misma ventana sirve para otros rescates: solo cambian los datos.');
  const lab = (t, x, y) => tx(t, x, y, 22, '#FFE3A0', 'start'), sub = (t, x, y) => tx(t, x, y, 18.5, MUT, 'start'), R = { name: 'Topo minero' };
  s += lab('Premio: el topo se equipa solo', 40, 146) + J.reward(40, 170, 760, 122, 3.4, 0, J.pic, { ...R, worn: true }) + lab('Premio: ya llevabas otra mascota', 40, 336) + J.reward(40, 360, 760, 122, 3.4, 0, J.pic, { ...R, worn: false });
  s += lab('Un solo botón, siempre en el mismo sitio', 40, 530);
  s += J.action(150, 560, 360, 76, 1, 0, {}) + J.action(430, 560, 300, 76, 3.45, 0, {}) + J.action(690, 560, 180, 76, 3.45, 0, { focus: 1 }) + sub('Durante la secuencia', 60, 668) + sub('Al terminar', 380, 668) + sub('Con mando', 640, 668);
  s += lab('Colores', 40, 724); [['Oro', C.RIM], ['Oro claro', C.RIML], ['Canto', C.RIMD], ['Crema', C.PAPER], ['Arena', C.PAPER2], ['Piedra', '#4A4363'], ['Tinta', I]].forEach(([n, c], i) => { s += rr(40 + i * 109, 748, 94, 62, 16, c, `stroke="${CREAM}" stroke-width="2"`) + tx(n, 87 + i * 109, 832, 17, CREAM) + tx(c, 87 + i * 109, 854, 14, MUT); });
  const box = (x, y, w, h) => rr(x, y, w, h, 22, '#312947', `stroke="${ST}" stroke-width="3"`), X = 860;
  s += box(X, 128, 700, 300) + lab('Lo que cambia en cada rescate', X + 28, 164);
  [['Modelo', 'el del juego, en un ViewportFrame'], ['Título', '¡TOPO RESCATADO!'], ['Mensaje', '¡Gracias por encontrarme!'], ['Premio', 'nombre, etiqueta y estado'], ['Gestos', 'qué piezas son las manos'], ['Sonidos', 'descubrimiento y melodía']].forEach(([a, b], i) => { s += tx(a, X + 28, 206 + i * 36, 21, CREAM, 'start') + tx(b, X + 180, 206 + i * 36, 19.5, MUT, 'start'); });
  s += box(X, 450, 700, 262) + lab('Reglas', X + 28, 486);
  ['Una a la vez. Si hay otra ventana abierta, espera su turno.', 'Los avisos grandes esperan a que esta termine.', 'Picar no la cierra por accidente: solo responde el botón.', 'Si nadie la cierra, se va sola 8 s después del final.', 'Al cerrar se borran conexiones, efectos y sonidos.'].forEach((l, i) => { s += pg(pts(4, X + 40, 528 + i * 36, 7, 0), G) + tx(l, X + 60, 528 + i * 36, 19.5, CREAM, 'start'); });
  s += box(X, 734, 700, 228) + lab('Con movimiento reducido', X + 28, 770);
  ['La ventana aparece ya completa, con un fundido corto.', 'Sin confeti, sin rebotes y con los rayos quietos.', 'El topo queda saludando y suena solo la melodía.', 'Nadie recibe destellos: la luz se enciende una vez y se queda.'].forEach((l, i) => { s += pg(pts(4, X + 40, 812 + i * 36, 7, 0), '#8FEFE6') + tx(l, X + 60, 812 + i * 36, 19.5, CREAM, 'start'); });
  return J.open(W, HH, s);
}
module.exports = [['4-Storyboard', storyboard, 1], ['5-Estados-y-piezas', parts, 1]];
