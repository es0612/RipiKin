import Foundation
import Testing
@testable import RipiKin

/// ストア用のスクショが、ねらった画面で止まるか (#17)
@MainActor
struct ScreenshotSceneTests {
    private func played(_ scene: ScreenshotScene) async -> PracticeViewModel {
        let (model, listener) = scene.makeModel(suiteName: "ScreenshotSceneTests.\(UUID().uuidString)")
        await scene.play(model, listener: listener)
        return model
    }

    @Test func 起動引数から場面を選ぶ() {
        #expect(ScreenshotScene(arguments: ["app", "--screenshot=result"]) == .result)
        #expect(ScreenshotScene(arguments: ["app", "--screenshot=none"]) == nil)
        #expect(ScreenshotScene(arguments: ["app"]) == nil)
    }

    @Test func 聞く前の場面は文を伏せたまま() async {
        #expect(await played(.ready).phase == .ready)
    }

    @Test func 話している場面は録音中で止まる() async throws {
        let (model, listener) = ScreenshotScene.listening.makeModel(suiteName: "ScreenshotSceneTests.\(UUID().uuidString)")
        let playing = Task { await ScreenshotScene.listening.play(model, listener: listener) }
        while model.phase != .listening { await Task.yield() }
        listener.keepsListening = false
        await playing.value
        guard case .result = model.phase else {
            Issue.record("録音を終えても結果に進まない")
            return
        }
    }

    @Test func 結果の場面には言えた単語と落ちた単語の両方がある() async throws {
        let model = await played(.result)
        guard case .result(let result) = model.phase else {
            Issue.record("結果の画面ではない")
            return
        }
        #expect(result.grade.hit.contains(true))
        #expect(result.grade.hit.contains(false))
        #expect(result.grade.score >= PracticeViewModel.chunkOfferScore)
    }

    @Test func 区切って練習の場面は途中の段の結果() async {
        let model = await played(.chunk)
        guard case .result = model.phase else {
            Issue.record("結果の画面ではない")
            return
        }
        #expect(model.chunkStep == 0)
        #expect(model.hasNextChunk)
    }

    @Test func レッスン前の場面は8問とつまずいた文を出す() async {
        let model = await played(.warmup)
        guard case .warmUpFinished(let summary) = model.phase else {
            Issue.record("終わりの画面ではない")
            return
        }
        #expect(summary.answeredCount == 8)
        #expect(summary.stumbled != nil)
    }
}
