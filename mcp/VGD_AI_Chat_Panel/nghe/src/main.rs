//! Đổi giọng nói tiếng Việt ra chữ ngay trên máy bằng TinyASR, cho khung chat VGD AI Chat (app/nghe.rb gọi). Không gọi ra mạng.
//!   VGD_nghe <thư mục model> <tệp tiếng> <tệp kết quả>
//! Tệp tiếng: tin thoại Telegram (OGG/Opus), hoặc số nguyên 16 bit, một kênh, 16 kHz, do trang khung chat thu.
//! Kết quả là JSON {"giay": độ dài, "chu": "lời nghe được"}, hoặc {"loi": lý do}.
//! Không dùng phần nhắc trước tên (set_context_phrases) của TinyASR: đo thì tên đúng hơn nhưng số bị sai theo ("một nghìn hai" thành "120"). Tên do app/nghe_chu.rb sửa.
use std::env;
use std::fs;
use std::os::raw::c_int;
use std::path::Path;

const TAN_SO: i32 = 16000;
/// Dài hơn chừng này giây thì không nhận
const DAI_NHAT: usize = 600;

/// Tách các gói Opus khỏi tệp OGG. Chỉ nhận một luồng, đúng kiểu tin thoại.
fn tach_ogg(b: &[u8]) -> Result<Vec<Vec<u8>>, &'static str> {
    let (mut i, mut goi, mut dang) = (0, Vec::new(), Vec::new());
    while i < b.len() {
        let dau = b.get(i..i + 27).ok_or("tệp bị cụt")?;
        if &dau[..4] != b"OggS" {
            return Err("tệp bị hỏng");
        }
        let n = dau[26] as usize;
        let bang = b.get(i + 27..i + 27 + n).ok_or("tệp bị cụt")?;
        let mut p = i + 27 + n;
        for &d in bang {
            dang.extend_from_slice(b.get(p..p + d as usize).ok_or("tệp bị cụt")?);
            p += d as usize;
            if d < 255 {
                goi.push(std::mem::take(&mut dang));
            }
        }
        i = p;
    }
    Ok(goi)
}

/// Giải mã ra một kênh 16 kHz (libopus tự hạ tần số và trộn kênh)
fn giai_ma(b: &[u8]) -> Result<Vec<f32>, &'static str> {
    let goi = tach_ogg(b)?;
    let dau = goi.first().filter(|g| g.len() >= 19 && g.starts_with(b"OpusHead")).ok_or("không phải tin thoại Opus")?;
    let bo = u16::from_le_bytes([dau[10], dau[11]]) as usize * TAN_SO as usize / 48000;
    let mut loi: c_int = 0;
    let d = unsafe { audiopus_sys::opus_decoder_create(TAN_SO, 1, &mut loi) };
    if d.is_null() || loi != 0 {
        return Err("không mở được bộ giải mã");
    }
    let (mut ra, mut khung) = (Vec::new(), vec![0f32; TAN_SO as usize * 120 / 1000]);
    for g in goi.iter().skip(2).filter(|g| !g.is_empty()) {
        let n = unsafe { audiopus_sys::opus_decode_float(d, g.as_ptr(), g.len() as i32, khung.as_mut_ptr(), khung.len() as c_int, 0) };
        if n > 0 {
            ra.extend_from_slice(&khung[..n as usize]);
        }
        if ra.len() > DAI_NHAT * TAN_SO as usize {
            break;
        }
    }
    unsafe { audiopus_sys::opus_decoder_destroy(d) };
    ra.drain(..bo.min(ra.len()));
    Ok(ra)
}

fn doc(p: &Path) -> Result<Vec<f32>, &'static str> {
    let b = fs::read(p).map_err(|_| "không đọc được tệp tiếng")?;
    let x = if b.starts_with(b"OggS") { giai_ma(&b)? } else { b.chunks_exact(2).map(|c| i16::from_le_bytes([c[0], c[1]]) as f32 / 32768.0).collect() };
    if x.len() > DAI_NHAT * TAN_SO as usize {
        return Err("dài quá 10 phút");
    }
    Ok(x)
}

fn chuoi(s: &str) -> String {
    let mut ra = String::from("\"");
    for c in s.chars() {
        match c {
            '"' | '\\' => ra.extend(['\\', c]),
            c if (c as u32) < 32 => ra.push(' '),
            c => ra.push(c),
        }
    }
    ra + "\""
}

fn lam(a: &[std::ffi::OsString]) -> Result<String, String> {
    let model = Path::new(&a[1]);
    let x = doc(Path::new(&a[2]))?;
    let mut m = tinyasr::Models::load_file(model.join("vi.tzf"), model.join("silero_vad.onnx"))?;
    // Chừa nhân cho phần mềm đang mở
    m.set_threads(std::thread::available_parallelism().map_or(1, |n| (n.get() / 2).clamp(1, 4)));
    let mut f = tinyasr::Transcription::new(&m, "vi", tinyasr::DEFAULT_BEAM)?;
    f.push(&x);
    f.finish();
    let chu: Vec<String> = f.flatten().map(|w| w.text.trim().to_string()).collect();
    Ok(format!("{{\"giay\":{:.1},\"chu\":{}}}", x.len() as f32 / TAN_SO as f32, chuoi(&chu.join(" "))))
}

fn main() {
    let a: Vec<_> = env::args_os().collect();
    if a.len() != 4 {
        eprintln!("VGD_nghe <thư mục model> <tệp tiếng> <tệp kết quả>");
        std::process::exit(2);
    }
    let ra = lam(&a).unwrap_or_else(|e| format!("{{\"loi\":{}}}", chuoi(&e)));
    if fs::write(&a[3], ra).is_err() {
        std::process::exit(1);
    }
}
