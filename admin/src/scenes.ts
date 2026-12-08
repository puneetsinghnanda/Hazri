// The live page's moving scenes on the admin website (23-live-captions LC8):
// the same drawing the designs use (tools/design/live_scenes.js) with the
// app's coastlines (tools/geo/countries-110m.json), placed as the app's live
// page places them (lib/features/live/ui/live_scene.dart, not compact).
import scenesJs from '../../tools/design/live_scenes.js?raw';
import world from '../../tools/geo/countries-110m.json';

type Draw = (ctx: CanvasRenderingContext2D, w: number, h: number, t: number, o: Record<string, unknown>) => void;
interface Scenes {
  draw: Record<'globe' | 'ikonkar' | 'jot', Draw>;
  LOOP: number;
}

let loaded: Scenes | null = null;

/** The globe's arcs in degrees, decoded from the TopoJSON as build_phase2.py does. */
function arcs(): number[][][] {
  const t = world as unknown as { transform: { scale: [number, number]; translate: [number, number] }; arcs: number[][][] };
  const [sx, sy] = t.transform.scale;
  const [tx, ty] = t.transform.translate;
  const out: number[][][] = [];
  for (const a of t.arcs) {
    let x = 0;
    let y = 0;
    const pts: number[][] = [];
    for (const [dx, dy] of a) {
      x += dx;
      y += dy;
      const pt = [Math.round((x * sx + tx) * 10) / 10, Math.round((y * sy + ty) * 10) / 10];
      const last = pts[pts.length - 1];
      if (!last || last[0] !== pt[0] || last[1] !== pt[1]) pts.push(pt);
    }
    if (pts.length > 1) out.push(pts);
  }
  return out;
}

function scenes(): Scenes {
  if (loaded) return loaded;
  const w = window as unknown as { HAZRI_SCENES_MANUAL?: boolean; HazriLiveScenes?: Scenes };
  w.HAZRI_SCENES_MANUAL = true;
  const el = document.createElement('script');
  el.textContent = scenesJs.replace('__MAP__', JSON.stringify(arcs()));
  document.head.appendChild(el);
  loaded = w.HazriLiveScenes!;
  return loaded;
}

/** Which scene each group draws, and where, as on the phone's live page. */
const PLACES: Record<string, { scene: 'globe' | 'ikonkar' | 'jot'; o: Record<string, unknown> }> = {
  'naam-simran': { scene: 'globe', o: { cx: 0.5, cy: 0.66, r: 0.4, ly: 0.35, ws: 0.085, text: 'ਵਾਹਿਗੁਰੂ' } },
  'mool-mantar': { scene: 'ikonkar', o: { cy: 0.42, m: 0.34, text: 'ੴ' } },
  'chaupai-sahib': { scene: 'jot', o: { by: 0.62, rh: 0.4 } },
};

/** Draws [groupId]'s scene into [canvas] at the time [now] gives, every
 * frame, until the canvas leaves the page. */
export function runScene(canvas: HTMLCanvasElement, groupId: string, now: () => number): void {
  const place = PLACES[groupId];
  if (!place) return;
  const s = scenes();
  const ctx = canvas.getContext('2d')!;
  const tick = () => {
    if (!document.body.contains(canvas)) return;
    const w = canvas.clientWidth;
    const h = canvas.clientHeight;
    const dpr = 2;
    if (canvas.width !== w * dpr) {
      canvas.width = w * dpr;
      canvas.height = h * dpr;
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    s.draw[place.scene](ctx, w, h, ((now() % s.LOOP) + s.LOOP) % s.LOOP, place.o);
    requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
}
