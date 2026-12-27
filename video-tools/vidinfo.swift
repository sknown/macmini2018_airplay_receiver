import Foundation
import AVFoundation
let dir = "/Users/dev/Library/Application Support/Recordly/recordings"
let files = (try! FileManager.default.contentsOfDirectory(atPath: dir)).filter{$0.hasSuffix(".mp4")}.sorted()
for f in files {
    let url = URL(fileURLWithPath: dir + "/" + f)
    let asset = AVURLAsset(url: url)
    let dur = CMTimeGetSeconds(asset.duration)
    var w=0, h=0, fps=0.0
    if let t = asset.tracks(withMediaType: .video).first {
        let s = t.naturalSize.applying(t.preferredTransform)
        w = Int(abs(s.width)); h = Int(abs(s.height)); fps = Double(t.nominalFrameRate)
    }
    let hasAudio = !asset.tracks(withMediaType: .audio).isEmpty
    print(String(format: "%@  dur=%.1fs  %dx%d  fps=%.1f  audio=%@", f, dur, w, h, fps, hasAudio ? "yes":"no"))
}
