use std::cmp::Ordering;

pub struct StickerOutput {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
    pub cut: bool,
}

fn convert_ycbcr(src: &[u8], n: usize) -> (Vec<f32>, Vec<f32>, Vec<f32>) {
    let mut y = Vec::with_capacity(n);
    let mut cb = Vec::with_capacity(n);
    let mut cr = Vec::with_capacity(n);
    for px in src.chunks_exact(4).take(n) {
        let r = px[0] as f64;
        let g = px[1] as f64;
        let b = px[2] as f64;
        let l = 0.299 * r + 0.587 * g + 0.114 * b;
        y.push(l as f32);
        cb.push((b - l) as f32);
        cr.push((r - l) as f32);
    }
    (y, cb, cr)
}

fn sobel_edges(y: &[f32], w: usize, h: usize) -> Vec<u8> {
    let n = w * h;
    let mut hard = vec![0u8; n];
    const LIMIT_SQ: f32 = 28.0 * 28.0;
    if w >= 3 && h >= 3 {
        for r in 1..h - 1 {
            let row = r * w;
            for c in 1..w - 1 {
                let i = row + c;
                let gx = y[i - w + 1] + 2.0 * y[i + 1] + y[i + w + 1]
                    - y[i - w - 1]
                    - 2.0 * y[i - 1]
                    - y[i + w - 1];
                let gy = y[i + w - 1] + 2.0 * y[i + w] + y[i + w + 1]
                    - y[i - w - 1]
                    - 2.0 * y[i - w]
                    - y[i - w + 1];
                if gx * gx + gy * gy > LIMIT_SQ {
                    hard[i] = 1;
                }
            }
        }
    }
    let mut wall = vec![0u8; n];
    if w >= 3 && h >= 3 {
        for r in 1..h - 1 {
            let row = r * w;
            for c in 1..w - 1 {
                let i = row + c;
                wall[i] = hard[i] | hard[i - 1] | hard[i + 1] | hard[i - w] | hard[i + w];
            }
        }
    }
    wall
}

fn box_blur(v: &mut [f32], tmp: &mut [f32], w: usize, h: usize) {
    if w == 0 || h == 0 {
        return;
    }
    const INV3: f32 = 1.0 / 3.0;
    for r in 0..h {
        let row = r * w;
        if w == 1 {
            tmp[row] = v[row];
            continue;
        }
        tmp[row] = (v[row] + v[row] + v[row + 1]) * INV3;
        for c in 1..w - 1 {
            tmp[row + c] = (v[row + c - 1] + v[row + c] + v[row + c + 1]) * INV3;
        }
        tmp[row + w - 1] = (v[row + w - 2] + v[row + w - 1] + v[row + w - 1]) * INV3;
    }
    if h == 1 {
        v[..w].copy_from_slice(&tmp[..w]);
        return;
    }
    for c in 0..w {
        v[c] = (tmp[c] + tmp[c] + tmp[w + c]) * INV3;
    }
    for r in 1..h - 1 {
        let r0 = (r - 1) * w;
        let r1 = r * w;
        let r2 = (r + 1) * w;
        for c in 0..w {
            v[r1 + c] = (tmp[r0 + c] + tmp[r1 + c] + tmp[r2 + c]) * INV3;
        }
    }
    let r_last = (h - 1) * w;
    let r_prev = (h - 2) * w;
    for c in 0..w {
        v[r_last + c] = (tmp[r_prev + c] + tmp[r_last + c] + tmp[r_last + c]) * INV3;
    }
}

fn median(xs: &mut [f64]) -> f64 {
    let mid = xs.len() / 2;
    let (_, val, _) = xs.select_nth_unstable_by(mid, |a, b| a.partial_cmp(b).unwrap_or(Ordering::Equal));
    *val
}

#[inline]
fn dist_sq(y: &[f32], cb: &[f32], cr: &[f32], a: usize, b: usize) -> f64 {
    let dy = y[a] as f64 - y[b] as f64;
    let db = cb[a] as f64 - cb[b] as f64;
    let dr = cr[a] as f64 - cr[b] as f64;
    0.3 * dy * dy + db * db + dr * dr
}

#[inline]
fn to_bg_sq(y: &[f32], cb: &[f32], cr: &[f32], my: f64, mb: f64, mr: f64, i: usize) -> f64 {
    let dy = y[i] as f64 - my;
    let db = cb[i] as f64 - mb;
    let dr = cr[i] as f64 - mr;
    0.3 * dy * dy + db * db + dr * dr
}

fn morph_open(m: &mut [u8], e: &mut [u8], w: usize, h: usize) {
    if w < 3 || h < 3 {
        return;
    }
    e.fill(0);
    for r in 1..h - 1 {
        let row = r * w;
        for c in 1..w - 1 {
            let i = row + c;
            e[i] = m[i] & m[i - 1] & m[i + 1] & m[i - w] & m[i + w];
        }
    }
    for r in 1..h - 1 {
        let row = r * w;
        for c in 1..w - 1 {
            let i = row + c;
            m[i] = e[i] | e[i - 1] | e[i + 1] | e[i - w] | e[i + w];
        }
    }
}

fn keep_main(m: &mut [u8], w: usize, h: usize) {
    let n = w * h;
    let mut label = vec![0i32; n];
    let mut sizes: Vec<usize> = vec![0];
    let mut touch: Vec<usize> = vec![0];
    let mut sx: Vec<f64> = vec![0.0];
    let mut sy: Vec<f64> = vec![0.0];
    let mut queue: Vec<u32> = Vec::with_capacity(n / 4);

    for i in 0..n {
        if m[i] == 0 || label[i] != 0 {
            continue;
        }
        let id = sizes.len() as i32;
        queue.clear();
        let mut head = 0usize;
        let mut count = 0usize;
        let mut edge = 0usize;
        let mut ax = 0.0f64;
        let mut ay = 0.0f64;
        label[i] = id;
        queue.push(i as u32);

        while head < queue.len() {
            let p = queue[head] as usize;
            head += 1;
            count += 1;
            let px = p % w;
            let py = p / w;
            ax += px as f64;
            ay += py as f64;
            if px == 0 || py == 0 || px == w - 1 || py == h - 1 {
                edge += 1;
            }
            if px > 0 {
                let q = p - 1;
                if m[q] == 1 && label[q] == 0 {
                    label[q] = id;
                    queue.push(q as u32);
                }
            }
            if px + 1 < w {
                let q = p + 1;
                if m[q] == 1 && label[q] == 0 {
                    label[q] = id;
                    queue.push(q as u32);
                }
            }
            if py > 0 {
                let q = p - w;
                if m[q] == 1 && label[q] == 0 {
                    label[q] = id;
                    queue.push(q as u32);
                }
            }
            if py + 1 < h {
                let q = p + w;
                if m[q] == 1 && label[q] == 0 {
                    label[q] = id;
                    queue.push(q as u32);
                }
            }
        }
        sizes.push(count);
        touch.push(edge);
        sx.push(ax / count as f64);
        sy.push(ay / count as f64);
    }

    if sizes.len() <= 1 {
        return;
    }
    let perimeter = (2 * (w + h)) as f64;
    let hw = w as f64 / 2.0;
    let hh = h as f64 / 2.0;
    let score = |id: usize| -> f64 {
        let dx = (sx[id] - hw) / hw;
        let dy = (sy[id] - hh) / hh;
        let centred = 1.0 - 0.55 * (dx * dx + dy * dy).sqrt().min(1.0);
        let edgy = if touch[id] as f64 > perimeter * 0.03 {
            0.4
        } else {
            1.0
        };
        sizes[id] as f64 * centred * edgy
    };

    let mut best = 1usize;
    let mut best_score = score(1);
    for id in 2..sizes.len() {
        let s = score(id);
        if s > best_score {
            best = id;
            best_score = s;
        }
    }

    let mut keep = vec![0u8; sizes.len()];
    for id in 1..sizes.len() {
        if id == best
            || (sizes[id] as f64 >= sizes[best] as f64 * 0.15
                && touch[id] as f64 <= perimeter * 0.01)
        {
            keep[id] = 1;
        }
    }
    for i in 0..n {
        if m[i] == 1 && keep[label[i] as usize] == 0 {
            m[i] = 0;
        }
    }
}

fn fill_holes<F>(m: &mut [u8], w: usize, h: usize, keep: Option<F>, min_hole: usize)
where
    F: Fn(usize) -> bool,
{
    let n = w * h;
    if n == 0 {
        return;
    }
    let mut out = vec![0u8; n];
    let mut queue: Vec<u32> = Vec::with_capacity(n / 4);
    let mut head = 0usize;

    let seed = |i: usize, out: &mut [u8], queue: &mut Vec<u32>| {
        if m[i] == 0 && out[i] == 0 {
            out[i] = 1;
            queue.push(i as u32);
        }
    };

    for x in 0..w {
        seed(x, &mut out, &mut queue);
        seed((h - 1) * w + x, &mut out, &mut queue);
    }
    for r in 0..h {
        seed(r * w, &mut out, &mut queue);
        seed(r * w + w - 1, &mut out, &mut queue);
    }

    while head < queue.len() {
        let p = queue[head] as usize;
        head += 1;
        let px = p % w;
        let py = p / w;
        if px > 0 {
            seed(p - 1, &mut out, &mut queue);
        }
        if px + 1 < w {
            seed(p + 1, &mut out, &mut queue);
        }
        if py > 0 {
            seed(p - w, &mut out, &mut queue);
        }
        if py + 1 < h {
            seed(p + w, &mut out, &mut queue);
        }
    }

    let Some(keep_fn) = keep else {
        for i in 0..n {
            if m[i] == 0 && out[i] == 0 {
                m[i] = 1;
            }
        }
        return;
    };

    let mut hole: Vec<u32> = Vec::new();
    for i in 0..n {
        if m[i] != 0 || out[i] != 0 {
            continue;
        }
        queue.clear();
        hole.clear();
        let mut h_head = 0usize;
        let mut open = 0usize;

        out[i] = 2;
        queue.push(i as u32);
        hole.push(i as u32);
        if keep_fn(i) {
            open += 1;
        }

        while h_head < queue.len() {
            let p = queue[h_head] as usize;
            h_head += 1;
            let px = p % w;
            let py = p / w;
            let mut visit = |q: usize| {
                if m[q] == 0 && out[q] == 0 {
                    out[q] = 2;
                    queue.push(q as u32);
                    hole.push(q as u32);
                    if keep_fn(q) {
                        open += 1;
                    }
                }
            };
            if px > 0 {
                visit(p - 1);
            }
            if px + 1 < w {
                visit(p + 1);
            }
            if py > 0 {
                visit(p - w);
            }
            if py + 1 < h {
                visit(p + w);
            }
        }

        let size = hole.len();
        let clear = size >= min_hole && open as f64 >= size as f64 * 0.8;
        if !clear {
            for &k in &hole {
                m[k as usize] = 1;
            }
        }
    }
}

fn chamfer_distance(inside: &[u8], w: usize, h: usize) -> Vec<f32> {
    const BIG: f32 = 1e9;
    const A: f32 = 1.0;
    const B: f32 = 1.4142;
    let n = w * h;
    let mut d = vec![0.0f32; n];
    for i in 0..n {
        d[i] = if inside[i] == 1 { 0.0 } else { BIG };
    }
    for r in 0..h {
        let row = r * w;
        for c in 0..w {
            let i = row + c;
            let mut v = d[i];
            if c > 0 {
                v = v.min(d[i - 1] + A);
            }
            if r > 0 {
                v = v.min(d[i - w] + A);
                if c > 0 {
                    v = v.min(d[i - w - 1] + B);
                }
                if c + 1 < w {
                    v = v.min(d[i - w + 1] + B);
                }
            }
            d[i] = v;
        }
    }
    for r in (0..h).rev() {
        let row = r * w;
        for c in (0..w).rev() {
            let i = row + c;
            let mut v = d[i];
            if c + 1 < w {
                v = v.min(d[i + 1] + A);
            }
            if r + 1 < h {
                v = v.min(d[i + w] + A);
                if c + 1 < w {
                    v = v.min(d[i + w + 1] + B);
                }
                if c > 0 {
                    v = v.min(d[i + w - 1] + B);
                }
            }
            d[i] = v;
        }
    }
    d
}

pub fn cutout_mask(w: usize, h: usize, src: &[u8], force: bool) -> Option<Vec<u8>> {
    let n = w.checked_mul(h)?;
    if n == 0 || n > u32::MAX as usize || src.len() < n * 4 {
        return None;
    }
    let (mut y, mut cb, mut cr) = convert_ycbcr(src, n);
    let wall = sobel_edges(&y, w, h);
    let mut tmp = vec![0.0f32; n];
    box_blur(&mut y, &mut tmp, w, h);
    box_blur(&mut cb, &mut tmp, w, h);
    box_blur(&mut cr, &mut tmp, w, h);

    let mut border: Vec<usize> = Vec::with_capacity(2 * w + 2 * h);
    for x in 0..w {
        border.push(x);
        border.push((h - 1) * w + x);
    }
    for r in 1..h.saturating_sub(1) {
        border.push(r * w);
        border.push(r * w + w - 1);
    }

    let mut by: Vec<f64> = border.iter().map(|&i| y[i] as f64).collect();
    let mut bb: Vec<f64> = border.iter().map(|&i| cb[i] as f64).collect();
    let mut br: Vec<f64> = border.iter().map(|&i| cr[i] as f64).collect();
    let my = median(&mut by);
    let mb = median(&mut bb);
    let mr = median(&mut br);

    let mut spread: Vec<f64> = border
        .iter()
        .map(|&i| to_bg_sq(&y, &cb, &cr, my, mb, mr, i).sqrt())
        .collect();
    spread.sort_unstable_by(|a, b| a.partial_cmp(b).unwrap_or(Ordering::Equal));
    let p80_idx = ((spread.len() as f64 * 0.8).floor() as usize).min(spread.len() - 1);
    let p80 = spread[p80_idx];
    if p80 > 30.0 && !force {
        return None;
    }

    let seed_limit = (p80 * 1.5 + 14.0).clamp(18.0, 60.0);
    let global_limit = seed_limit * 1.9;
    let seed_limit_sq = seed_limit * seed_limit;
    let global_limit_sq = global_limit * global_limit;
    const STEP_SQ: f64 = 9.0 * 9.0;

    let mut bg = vec![0u8; n];
    let mut queue: Vec<u32> = Vec::with_capacity(n / 2);
    for &i in &border {
        if bg[i] == 0 && to_bg_sq(&y, &cb, &cr, my, mb, mr, i) <= seed_limit_sq {
            bg[i] = 1;
            queue.push(i as u32);
        }
    }
    let min_seed = border.len() as f64 * if force { 0.05 } else { 0.35 };
    if (queue.len() as f64) < min_seed {
        return None;
    }

    let mut head = 0usize;
    while head < queue.len() {
        let p = queue[head] as usize;
        head += 1;
        let px = p % w;
        let py = p / w;
        let mut visit = |q: usize| {
            if bg[q] != 0 || wall[q] != 0 {
                return;
            }
            if dist_sq(&y, &cb, &cr, p, q) <= STEP_SQ {
                let is_global = to_bg_sq(&y, &cb, &cr, my, mb, mr, q) <= global_limit_sq;
                let is_shadow = if is_global {
                    false
                } else {
                    let db = cb[q] as f64 - mb;
                    let dr = cr[q] as f64 - mr;
                    let yq = y[q] as f64;
                    db * db + dr * dr < 64.0 && yq < my && yq > my * 0.5
                };
                if is_global || is_shadow {
                    bg[q] = 1;
                    queue.push(q as u32);
                }
            }
        };
        if px > 0 {
            visit(p - 1);
        }
        if px + 1 < w {
            visit(p + 1);
        }
        if py > 0 {
            visit(p - w);
        }
        if py + 1 < h {
            visit(p + w);
        }
    }

    let mut grow: Vec<u32> = Vec::new();
    for _ in 0..3 {
        grow.clear();
        for i in 0..n {
            if bg[i] != 0 || wall[i] == 0 {
                continue;
            }
            if to_bg_sq(&y, &cb, &cr, my, mb, mr, i) > global_limit_sq {
                continue;
            }
            let px = i % w;
            let py = i / w;
            if (px > 0 && bg[i - 1] != 0)
                || (px + 1 < w && bg[i + 1] != 0)
                || (py > 0 && bg[i - w] != 0)
                || (py + 1 < h && bg[i + w] != 0)
            {
                grow.push(i as u32);
            }
        }
        for &i in &grow {
            bg[i as usize] = 1;
        }
    }

    for v in &mut bg {
        *v = if *v == 0 { 1 } else { 0 };
    }
    let mut fg = bg;
    let mut ebuf = vec![0u8; n];
    morph_open(&mut fg, &mut ebuf, w, h);
    morph_open(&mut fg, &mut ebuf, w, h);
    keep_main(&mut fg, w, h);
    let min_hole = (n as f64 * 0.002).round() as usize;
    fill_holes(
        &mut fg,
        w,
        h,
        Some(|i: usize| to_bg_sq(&y, &cb, &cr, my, mb, mr, i) <= seed_limit_sq),
        min_hole,
    );

    let edge: usize = border.iter().map(|&i| fg[i] as usize).sum();
    if edge as f64 > border.len() as f64 * if force { 0.6 } else { 0.2 } {
        return None;
    }
    let area: usize = fg.iter().map(|&v| v as usize).sum();
    let share = area as f64 / n as f64;
    if share < if force { 0.02 } else { 0.04 } || share > if force { 0.97 } else { 0.93 } {
        return None;
    }
    Some(fg)
}

fn outlined(w: usize, h: usize, src: &[u8], mask: &[u8], cut: bool) -> StickerOutput {
    let mut x0 = w;
    let mut y0 = h;
    let mut x1: isize = -1;
    let mut y1: isize = -1;
    for r in 0..h {
        let row = r * w;
        for c in 0..w {
            if mask[row + c] == 0 {
                continue;
            }
            if c < x0 {
                x0 = c;
            }
            if c as isize > x1 {
                x1 = c as isize;
            }
            if r < y0 {
                y0 = r;
            }
            if r as isize > y1 {
                y1 = r as isize;
            }
        }
    }
    if x1 < 0 || y1 < 0 {
        return StickerOutput {
            width: 0,
            height: 0,
            rgba: Vec::new(),
            cut: false,
        };
    }

    let bw = (x1 as usize) - x0 + 1;
    let bh = (y1 as usize) - y0 + 1;
    let ring = ((bw.max(bh) as f64 * 0.035).round() as usize).max(5);
    let pad = ring + 3;
    let ow = bw + pad * 2;
    let oh = bh + pad * 2;
    let on = ow * oh;

    let mut inside = vec![0u8; on];
    for r in 0..bh {
        let src_row = (y0 + r) * w + x0;
        let dst_row = (r + pad) * ow + pad;
        for c in 0..bw {
            if mask[src_row + c] == 1 {
                inside[dst_row + c] = 1;
            }
        }
    }

    let mut alpha = vec![0.0f32; on];
    if ow >= 3 && oh >= 3 {
        for r in 1..oh - 1 {
            for c in 1..ow - 1 {
                let mut s = 0u32;
                for dy in 0..3 {
                    let row = (r + dy - 1) * ow + c - 1;
                    s += inside[row] as u32 + inside[row + 1] as u32 + inside[row + 2] as u32;
                }
                let idx = r * ow + c;
                alpha[idx] = if inside[idx] == 1 {
                    if s >= 9 {
                        1.0
                    } else {
                        0.55 + s as f32 / 20.0
                    }
                } else if s > 0 {
                    s as f32 / 18.0
                } else {
                    0.0
                };
            }
        }
    }

    let dist = chamfer_distance(&inside, ow, oh);
    let mut out = vec![0u8; on * 4];
    let ring_f = ring as f64;
    for r in 0..oh {
        let sr = r as isize - pad as isize + y0 as isize;
        let in_r = sr >= 0 && (sr as usize) < h;
        let row = r * ow;
        for c in 0..ow {
            let o = row + c;
            let a = (alpha[o] as f64).clamp(0.0, 1.0);
            let ring01 = (ring_f - dist[o] as f64 + 0.5).clamp(0.0, 1.0);
            let total = a + ring01 * (1.0 - a);
            if total <= 0.0 {
                continue;
            }
            let sc = c as isize - pad as isize + x0 as isize;
            let in_img = in_r && sc >= 0 && (sc as usize) < w;
            let si = if in_img {
                (sr as usize * w + sc as usize) * 4
            } else {
                0
            };
            let oi = o * 4;
            for k in 0..3 {
                let s = if in_img { src[si + k] as f64 } else { 255.0 };
                let val = ((s * a + 255.0 * ring01 * (1.0 - a)) / total).round();
                out[oi + k] = val.clamp(0.0, 255.0) as u8;
            }
            out[oi + 3] = (total * 255.0).round().clamp(0.0, 255.0) as u8;
        }
    }
    StickerOutput {
        width: ow as u32,
        height: oh as u32,
        rgba: out,
        cut,
    }
}

fn framed(w: usize, h: usize, src: &[u8]) -> StickerOutput {
    let side = w.min(h);
    let ox = (w - side) / 2;
    let oy = (h - side) / 2;
    let mut crop = vec![0u8; side * side * 4];
    for r in 0..side {
        let from = ((oy + r) * w + ox) * 4;
        let to = r * side * 4;
        crop[to..to + side * 4].copy_from_slice(&src[from..from + side * 4]);
    }
    let mut mask = vec![0u8; side * side];
    let radius = side as f64 * 0.16;
    let r_sq = radius * radius;
    for r in 0..side {
        let rf = r as f64;
        let dy = 0.0f64.max((radius - rf).max(rf - (side - 1) as f64 + radius));
        let dy_sq = dy * dy;
        let row = r * side;
        for c in 0..side {
            let cf = c as f64;
            let dx = 0.0f64.max((radius - cf).max(cf - (side - 1) as f64 + radius));
            if dx * dx + dy_sq <= r_sq {
                mask[row + c] = 1;
            }
        }
    }
    outlined(side, side, &crop, &mask, false)
}

pub fn process_sticker(w: usize, h: usize, src: &[u8], want_cut: bool) -> StickerOutput {
    let mask = if want_cut {
        cutout_mask(w, h, src, false).or_else(|| cutout_mask(w, h, src, true))
    } else {
        None
    };
    match mask {
        Some(m) => outlined(w, h, src, &m, true),
        None => framed(w, h, src),
    }
}

pub fn render_masked(w: usize, h: usize, src: &[u8], mask: &[u8]) -> StickerOutput {
    let n = w * h;
    if n == 0 || src.len() < n * 4 || mask.len() < n {
        return StickerOutput {
            width: 0,
            height: 0,
            rgba: Vec::new(),
            cut: false,
        };
    }
    let mut clean = mask[..n].to_vec();
    let mut ebuf = vec![0u8; n];
    morph_open(&mut clean, &mut ebuf, w, h);
    outlined(w, h, src, &clean, true)
}

pub fn region_at(w: usize, h: usize, src: &[u8], x0: i32, y0: i32) -> Vec<u8> {
    let n = match w.checked_mul(h) {
        Some(v) if v > 0 && v <= u32::MAX as usize && src.len() >= v * 4 => v,
        _ => return Vec::new(),
    };
    let (mut y, mut cb, mut cr) = convert_ycbcr(src, n);
    let wall = sobel_edges(&y, w, h);
    let mut tmp = vec![0.0f32; n];
    box_blur(&mut y, &mut tmp, w, h);
    box_blur(&mut cb, &mut tmp, w, h);
    box_blur(&mut cr, &mut tmp, w, h);

    let cx = x0.clamp(0, w as i32 - 1) as usize;
    let cy = y0.clamp(0, h as i32 - 1) as usize;
    let seed = cy * w + cx;

    const MAX_SEED_SQ: f64 = 34.0 * 34.0;
    const MAX_STEP_SQ: f64 = 10.0 * 10.0;
    const MAX_WALL_SQ: f64 = 14.0 * 14.0;

    let mut out = vec![0u8; n];
    let mut queue: Vec<u32> = Vec::with_capacity(n / 4);
    out[seed] = 1;
    queue.push(seed as u32);
    let mut head = 0usize;
    while head < queue.len() {
        let p = queue[head] as usize;
        head += 1;
        let px = p % w;
        let py = p / w;
        let mut visit = |q: usize| {
            if out[q] != 0 {
                return;
            }
            let ds = dist_sq(&y, &cb, &cr, q, seed);
            if ds <= MAX_SEED_SQ
                && dist_sq(&y, &cb, &cr, p, q) <= MAX_STEP_SQ
                && (wall[q] == 0 || ds <= MAX_WALL_SQ)
            {
                out[q] = 1;
                queue.push(q as u32);
            }
        };
        if px > 0 {
            visit(p - 1);
        }
        if px + 1 < w {
            visit(p + 1);
        }
        if py > 0 {
            visit(p - w);
        }
        if py + 1 < h {
            visit(p + w);
        }
    }

    let mut grow: Vec<u32> = Vec::new();
    for _ in 0..2 {
        grow.clear();
        for i in 0..n {
            if out[i] != 0 {
                continue;
            }
            let px = i % w;
            let py = i / w;
            if (px > 0 && out[i - 1] != 0)
                || (px + 1 < w && out[i + 1] != 0)
                || (py > 0 && out[i - w] != 0)
                || (py + 1 < h && out[i + w] != 0)
            {
                grow.push(i as u32);
            }
        }
        for &i in &grow {
            out[i as usize] = 1;
        }
    }

    fill_holes::<fn(usize) -> bool>(&mut out, w, h, None, 0);
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn synthetic_image(w: usize, h: usize) -> Vec<u8> {
        let mut px = vec![0u8; w * h * 4];
        let cx = w as f64 / 2.0;
        let cy = h as f64 / 2.0;
        let rx = w as f64 * 0.28;
        let ry = h as f64 * 0.30;
        for y in 0..h {
            for x in 0..w {
                let i = (y * w + x) * 4;
                let dx = (x as f64 - cx) / rx;
                let dy = (y as f64 - cy) / ry;
                let d = dx * dx + dy * dy;
                if d < 1.0 {
                    let shade = (120.0 + 60.0 * (x as f64 * 0.08).sin() * (y as f64 * 0.08).cos())
                        .round()
                        .clamp(0.0, 255.0) as u8;
                    px[i] = shade;
                    px[i + 1] = (40.0 + (d * 140.0).round()).clamp(0.0, 255.0) as u8;
                    px[i + 2] = 60;
                    px[i + 3] = 255;
                } else {
                    let n = ((x * 37 + y * 17) % 11) as i32 - 5;
                    px[i] = (238 + n).clamp(0, 255) as u8;
                    px[i + 1] = (236 + n).clamp(0, 255) as u8;
                    px[i + 2] = (232 + n).clamp(0, 255) as u8;
                    px[i + 3] = 255;
                }
            }
        }
        px
    }

    #[test]
    fn cutout_mask_matches_synthetic_foreground() {
        let img = synthetic_image(512, 512);
        let mask = cutout_mask(512, 512, &img, false).expect("mask should be found");
        let fg: usize = mask.iter().map(|&v| v as usize).sum();
        assert_eq!(mask.len(), 512 * 512);
        assert!(fg > 60_000 && fg < 80_000, "unexpected fg={fg}");
    }

    #[test]
    fn process_and_region_work_safely() {
        let img = synthetic_image(256, 256);
        let out = process_sticker(256, 256, &img, true);
        assert!(out.cut);
        assert!(out.width > 0 && out.height > 0);
        assert_eq!(out.rgba.len(), (out.width as usize) * (out.height as usize) * 4);

        let reg = region_at(256, 256, &img, 128, 128);
        assert_eq!(reg.len(), 256 * 256);
        assert_eq!(reg[128 * 256 + 128], 1);

        let empty_render = render_masked(4, 4, &[0u8; 64], &[0u8; 16]);
        assert_eq!(empty_render.width, 0);
        assert_eq!(empty_render.height, 0);
    }

    #[test]
    fn bench_cutout_mask_release() {
        for side in [512usize, 900usize] {
            let img = synthetic_image(side, side);
            let _ = cutout_mask(side, side, &img, false);
            let start = std::time::Instant::now();
            let mut fg = 0usize;
            for _ in 0..5 {
                let m = cutout_mask(side, side, &img, false).unwrap();
                fg = m.iter().map(|&v| v as usize).sum();
            }
            let avg_ms = start.elapsed().as_secs_f64() * 1000.0 / 5.0;
            println!("RUST cutout_mask({side}x{side}): {avg_ms:.2} ms avg (fg={fg})");
        }
    }
}
