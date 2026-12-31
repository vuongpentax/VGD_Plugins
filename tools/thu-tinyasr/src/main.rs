//! Bản thử: đọc tin thoại Telegram (OGG/Opus), đổi ra chữ tiếng Việt bằng TinyASR ngay trên máy.
//! thu-tinyasr <thư mục model> <số luồng> <file.ogg>...
use std::os::raw::c_int;
use std::time::Instant;

const TAN_SO: i32 = 16000;

/// Tách các gói Opus khỏi file OGG. Chỉ nhận một luồng, đúng kiểu tin thoại.
fn tach_ogg(b: &[u8]) -> Result<Vec<Vec<u8>>, &'static str> {
    let (mut i, mut goi, mut dang) = (0, Vec::new(), Vec::new());
    while i < b.len() {
        let dau = b.get(i..i + 27).ok_or("OGG bị cụt")?;
        if &dau[..4] != b"OggS" {
            return Err("không phải OGG");
        }
        let n = dau[26] as usize;
        let bang = b.get(i + 27..i + 27 + n).ok_or("OGG bị cụt")?;
        let mut p = i + 27 + n;
        for &d in bang {
            dang.extend_from_slice(b.get(p..p + d as usize).ok_or("OGG bị cụt")?);
            p += d as usize;
            if d < 255 {
                goi.push(std::mem::take(&mut dang));
            }
        }
        i = p;
    }
    Ok(goi)
}

/// Giải mã ra âm thanh một kênh 16 kHz, đúng dạng TinyASR cần (libopus tự hạ tần số và trộn kênh).
fn giai_ma(b: &[u8]) -> Result<Vec<f32>, &'static str> {
    let goi = tach_ogg(b)?;
    let dau = goi.first().filter(|g| g.len() >= 19 && g.starts_with(b"OpusHead")).ok_or("không phải Opus")?;
    let bo = u16::from_le_bytes([dau[10], dau[11]]) as usize * TAN_SO as usize / 48000;
    let mut loi: c_int = 0;
    let d = unsafe { audiopus_sys::opus_decoder_create(TAN_SO, 1, &mut loi) };
    if d.is_null() || loi != 0 {
        return Err("không mở được bộ giải mã Opus");
    }
    let (mut ra, mut khung) = (Vec::new(), vec![0f32; TAN_SO as usize * 120 / 1000]);
    for g in goi.iter().skip(2) {
        let n = unsafe {
            audiopus_sys::opus_decode_float(d, g.as_ptr(), g.len() as i32, khung.as_mut_ptr(), khung.len() as c_int, 0)
        };
        if n > 0 {
            ra.extend_from_slice(&khung[..n as usize]);
        }
    }
    unsafe { audiopus_sys::opus_decoder_destroy(d) };
    ra.drain(..bo.min(ra.len()));
    Ok(ra)
}

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let t = Instant::now();
    let mut m = tinyasr::Models::load_file(format!("{}/vi.tzf", a[1]), format!("{}/silero_vad.onnx", a[1])).unwrap();
    m.set_threads(a[2].parse().unwrap());
    println!("nap_ms={}", t.elapsed().as_millis());
    for p in &a[3..] {
        let t = Instant::now();
        let x = match std::fs::read(p).map_err(|_| "không đọc được file").and_then(|b| giai_ma(&b)) {
            Ok(x) => x,
            Err(e) => {
                println!("{p}: {e}");
                continue;
            }
        };
        let gm = t.elapsed().as_secs_f64();
        let mut f = tinyasr::Transcription::new(&m, "vi", tinyasr::DEFAULT_BEAM).unwrap();
        f.push(&x);
        f.finish();
        let chu: Vec<String> = f.flatten().map(|w| w.text).collect();
        let s = x.len() as f64 / TAN_SO as f64;
        println!("{p}: dai={s:.2}s giai_ma={:.0}ms tong={:.2}s | {}", gm * 1000.0, t.elapsed().as_secs_f64(), chu.join(" ").trim());
    }
}
