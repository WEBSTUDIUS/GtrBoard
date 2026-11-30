import Foundation
import NAMBridge

/// A prepared stereo pair of mono Neural Amp Modeler captures.
final class NAMNode: FXNode {
    let kind = FXKind.nam

    private var model: OpaquePointer?
    private var inputGain = Smoothed(1)
    private var outputGain = Smoothed(1)

    var latencyFrames: Int { model.map { Int(gtr_nam_latency($0)) } ?? 0 }

    deinit {
        if let model { gtr_nam_destroy(model) }
    }

    func load(_ url: URL?, sampleRate: Double) throws {
        let prepared = try url.map { try Self.makeModel(url: $0, sampleRate: sampleRate) }
        if let model { gtr_nam_destroy(model) }
        model = prepared
    }

    static func validate(url: URL) throws {
        let model = try makeModel(url: url, sampleRate: 48_000)
        gtr_nam_destroy(model)
    }

    private static func makeModel(url: URL, sampleRate: Double) throws -> OpaquePointer {
        var message = [CChar](repeating: 0, count: 512)
        guard let model = url.path.withCString({ gtr_nam_create($0, sampleRate, &message, message.count) }) else {
            throw NAMLoadError(message: String(cString: message))
        }
        return model
    }

    func prepare(sampleRate: Double, maxFrames: Int) {}

    func reset() {
        // The model is prepared on the engine control queue. Its recurrent
        // state stays with the chain during preset transitions.
        inputGain.snap()
        outputGain.snap()
    }

    func apply(values: UnsafePointer<Double>, count: Int) {
        inputGain.set(dbToGain(parameterValue(values, 0, count: count, fallback: 0)))
        outputGain.set(dbToGain(parameterValue(values, 1, count: count, fallback: 0)))
    }

    func process(left: UnsafeMutablePointer<Double>, right: UnsafeMutablePointer<Double>, frames: Int) {
        guard let model else { return }
        for index in 0..<frames {
            let gain = inputGain.step(0.0025)
            left[index] *= gain
            right[index] *= gain
        }
        gtr_nam_process(model, left, right, Int32(frames))
        for index in 0..<frames {
            let gain = outputGain.step(0.0025)
            left[index] = left[index].isFinite ? left[index] * gain : 0
            right[index] = right[index].isFinite ? right[index] * gain : 0
        }
    }
}

private struct NAMLoadError: LocalizedError {
    let message: String
    var errorDescription: String? { "Couldn’t load NAM model. \(message)" }
}
