import Foundation
import AVFoundation
import CoreGraphics

let dir = "/Users/dev/Library/Application Support/Recordly/recordings"
let files = [
    "recording-1798285066824.mp4",
    "recording-1798285941975.mp4",
    "recording-1798345411240.mp4",
    "recording-1798345597782.mp4",
]
let outPath = "/Users/dev/Desktop/AirPlay修改过程-合集.mp4"
try? FileManager.default.removeItem(atPath: outPath)

let renderSize = CGSize(width: 704, height: 790)
let comp = AVMutableComposition()
let vtrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
var cursor = CMTime.zero
var instructions: [AVMutableVideoCompositionInstruction] = []

for f in files {
    let url = URL(fileURLWithPath: dir + "/" + f)
    let asset = AVURLAsset(url: url)
    let track = asset.tracks(withMediaType: .video).first!
    let dur = asset.duration
    let range = CMTimeRange(start: .zero, duration: dur)
    try vtrack.insertTimeRange(range, of: track, at: cursor)

    let nat = track.naturalSize
    let tf = track.preferredTransform
    let bounds = CGRect(origin: .zero, size: nat)
    let transformed = bounds.applying(tf)
    let tw = transformed.width, th = transformed.height
    let scale = min(renderSize.width / tw, renderSize.height / th)
    var t = tf.concatenating(CGAffineTransform(translationX: -transformed.origin.x, y: -transformed.origin.y))
    t = t.concatenating(CGAffineTransform(scaleX: scale, y: scale))
    let dx = (renderSize.width - tw * scale) / 2
    let dy = (renderSize.height - th * scale) / 2
    t = t.concatenating(CGAffineTransform(translationX: dx, y: dy))

    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: vtrack)
    layer.setTransform(t, at: .zero)
    layer.setOpacity(1.0, at: .zero)

    let inst = AVMutableVideoCompositionInstruction()
    inst.timeRange = CMTimeRange(start: cursor, duration: dur)
    inst.layerInstructions = [layer]
    instructions.append(inst)

    print(String(format: "clip %@: %.2fs scale=%.4f offset=(%.1f,%.1f)", f, CMTimeGetSeconds(dur), scale, dx, dy))
    cursor = cursor + dur
}

let vc = AVMutableVideoComposition()
vc.renderSize = renderSize
vc.frameDuration = CMTime(value: 1, timescale: 30)
vc.instructions = instructions

let exporter = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality)!
exporter.outputURL = URL(fileURLWithPath: outPath)
exporter.outputFileType = .mp4
exporter.videoComposition = vc
exporter.shouldOptimizeForNetworkUse = true

let sem = DispatchSemaphore(value: 0)
let timer = DispatchSource.makeTimerSource(queue: .global())
var last = -1
timer.schedule(deadline: .now() + 5, repeating: 5)
timer.setEventHandler {
    let p = Int(exporter.progress * 100)
    if p != last { last = p; print("progress \(p)%"); fflush(stdout) }
}
timer.resume()
exporter.exportAsynchronously { sem.signal() }
sem.wait()
timer.cancel()
print("status=\(exporter.status.rawValue) error=\(String(describing: exporter.error))")
print("OUT \(outPath)")
