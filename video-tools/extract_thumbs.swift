import Foundation
import AVFoundation
import AppKit
let dir = "/Users/dev/Library/Application Support/Recordly/recordings"
let files = ["recording-1798285066824.mp4","recording-1798285941975.mp4","recording-1798345411240.mp4","recording-1798345597782.mp4"]
try? FileManager.default.createDirectory(atPath: "/tmp/thumbs", withIntermediateDirectories: true)
for (i,f) in files.enumerated() {
    let asset = AVURLAsset(url: URL(fileURLWithPath: dir + "/" + f))
    let gen = AVAssetImageGenerator(asset: asset)
    gen.appliesPreferredTrackTransform = true
    let dur = CMTimeGetSeconds(asset.duration)
    let t = CMTime(seconds: min(2.0, max(0.2, dur*0.05)), preferredTimescale: 600)
    if let cg = try? gen.copyCGImage(at: t, actualTime: nil) {
        let rep = NSBitmapImageRep(cgImage: cg)
        let data = rep.representation(using: .png, properties: [:])!
        try? data.write(to: URL(fileURLWithPath: "/tmp/thumbs/\(i+1).png"))
        print("thumb", i+1, f, cg.width, cg.height, "dur", dur)
    } else { print("thumb fail", i+1, f) }
    if let tr = asset.tracks(withMediaType: .video).first {
        print("   natural", tr.naturalSize, "transform", tr.preferredTransform, "codec", tr.formatDescriptions.first.map{ CMFormatDescriptionGetMediaSubType($0 as! CMFormatDescription) } ?? 0)
    }
}
