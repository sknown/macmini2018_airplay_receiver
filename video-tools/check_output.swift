import Foundation
import AVFoundation
import AppKit
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let asset = AVURLAsset(url: url)
let d = CMTimeGetSeconds(asset.duration)
if let t = asset.tracks(withMediaType: .video).first {
    let s = t.naturalSize.applying(t.preferredTransform)
    print(String(format: "dur=%.2fs  %dx%d  fps=%.1f  videoTracks=%d audioTracks=%d", d, Int(abs(s.width)), Int(abs(s.height)), Double(t.nominalFrameRate), asset.tracks(withMediaType: .video).count, asset.tracks(withMediaType: .audio).count))
}
for (i,sec) in [1.0, 2416.0, 2436.0, d-2.0].enumerated() {
    let gen = AVAssetImageGenerator(asset: asset)
    gen.appliesPreferredTrackTransform = true
    if let cg = try? gen.copyCGImage(at: CMTime(seconds: sec, preferredTimescale: 600), actualTime: nil) {
        let rep = NSBitmapImageRep(cgImage: cg)
        try? rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "/tmp/out_\(i).png"))
        print("frame at \(sec)s: \(cg.width)x\(cg.height)")
    } else { print("frame fail at \(sec)") }
}
