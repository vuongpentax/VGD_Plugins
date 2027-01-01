//! Đọc chữ tiếng Việt thành tiếng ngay trên máy bằng vina-tts, cho khung chat VGD AI Chat (app/doc.rb gọi). Không gọi ra mạng.
//!   VGD_doc <thư mục có speech.vina> <tệp chữ UTF-8> <tệp WAV ra> <tên giọng>
//! Thoát mã 0 là xong; hỏng thì in lý do ra stderr và không có tệp WAV.
use std::env;
use std::fs;
use std::path::Path;
use vina_tts::{audio, Options, Tts};

fn lam(a: &[String]) -> Result<(), String> {
    let chu = fs::read_to_string(&a[2]).map_err(|e| e.to_string())?;
    // Chừa nhân cho phần mềm đang mở
    let luong = std::thread::available_parallelism().map_or(1, |n| (n.get() / 2).clamp(1, 4));
    let doc = Tts::with_threads(Path::new(&a[1]), luong).map_err(|e| e.to_string())?;
    let y = Options { voice: a[4].clone(), ..Options::default() };
    let tieng = doc.speak(&chu, &y).map_err(|e| e.to_string())?;
    audio::write_wav(Path::new(&a[3]), &tieng.samples, tieng.rate).map_err(|e| e.to_string())
}

fn main() {
    let a: Vec<String> = env::args_os().map(|t| t.to_string_lossy().into_owned()).collect();
    if a.len() != 5 {
        eprintln!("VGD_doc <thư mục có speech.vina> <tệp chữ> <tệp WAV ra> <tên giọng>");
        std::process::exit(2);
    }
    if let Err(e) = lam(&a) {
        eprintln!("{e}");
        std::process::exit(1);
    }
}
