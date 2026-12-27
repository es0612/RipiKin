import AVFoundation
import Testing
@testable import RipiKin

/// 実際にどこから鳴るかは実機でしか確かめられない。ここでは設定の組み合わせだけを守る（#28）
@Suite("音の出口の設定")
struct PracticeAudioSessionTests {
    @Test("Bluetooth のイヤホンを出口の候補に入れる")
    func allowsBluetoothOutput() {
        #expect(PracticeAudioSession.options.contains(.allowBluetoothA2DP))
    }

    @Test("何もつないでいないときはスピーカーから鳴らす")
    func defaultsToSpeaker() {
        #expect(PracticeAudioSession.options.contains(.defaultToSpeaker))
    }

    @Test("通話用の Bluetooth 接続にはしない")
    func avoidsHandsFreeProfile() {
        #expect(!PracticeAudioSession.options.contains(.allowBluetoothHFP))
    }

    @Test("この組み合わせを OS が受け付ける")
    func isAcceptedBySystem() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: PracticeAudioSession.options)
        #expect(session.categoryOptions == PracticeAudioSession.options)
    }
}
