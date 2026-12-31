use crate::calculations::sticker_ops::{self, StickerOutput};

#[flutter_rust_bridge::frb(sync)]
pub fn sticker_cutout_mask_sync(w: u32, h: u32, src: Vec<u8>, force: bool) -> Option<Vec<u8>> {
    sticker_ops::cutout_mask(w as usize, h as usize, &src, force)
}

pub fn sticker_draft_mask(w: u32, h: u32, src: Vec<u8>) -> Option<Vec<u8>> {
    let wu = w as usize;
    let hu = h as usize;
    sticker_ops::cutout_mask(wu, hu, &src, false)
        .or_else(|| sticker_ops::cutout_mask(wu, hu, &src, true))
}

pub fn sticker_process(w: u32, h: u32, src: Vec<u8>, want_cut: bool) -> StickerOutput {
    sticker_ops::process_sticker(w as usize, h as usize, &src, want_cut)
}

pub fn sticker_render_masked(w: u32, h: u32, src: Vec<u8>, mask: Vec<u8>) -> StickerOutput {
    sticker_ops::render_masked(w as usize, h as usize, &src, &mask)
}

pub fn sticker_region_at(w: u32, h: u32, src: Vec<u8>, x0: i32, y0: i32) -> Vec<u8> {
    sticker_ops::region_at(w as usize, h as usize, &src, x0, y0)
}
