import Foundation
import Testing
@testable import RipiKin

/// 文字と地の色の組が、明るい表示でも暗い表示でも読めるか（WCAG の比。小さい文字は 4.5 以上、絵と棒は 3 以上）
struct AppPaletteTests {
    struct Pair: Sendable, CustomTestStringConvertible {
        let name: String
        let front: Tone
        let back: Tone
        var minimum = 4.5
        var testDescription: String { name }
    }

    static let pairs = [
        Pair(name: "文字/地", front: AppPalette.ink, back: AppPalette.page),
        Pair(name: "文字/札", front: AppPalette.ink, back: AppPalette.card),
        Pair(name: "文字/枠", front: AppPalette.ink, back: AppPalette.slot),
        Pair(name: "補助/地", front: AppPalette.inkSoft, back: AppPalette.page),
        Pair(name: "補助/札", front: AppPalette.inkSoft, back: AppPalette.card),
        Pair(name: "補助/枠", front: AppPalette.inkSoft, back: AppPalette.slot),
        Pair(name: "押せる文字/地", front: AppPalette.accentText, back: AppPalette.page),
        Pair(name: "押せる文字/札", front: AppPalette.accentText, back: AppPalette.card),
        Pair(name: "押せる文字/枠", front: AppPalette.accentText, back: AppPalette.slot),
        Pair(name: "青の上の文字", front: AppPalette.onBlue, back: AppPalette.blue),
        Pair(name: "帯の文字", front: AppPalette.onHeader, back: AppPalette.header),
        Pair(name: "帯の補助", front: AppPalette.onHeaderSoft, back: AppPalette.header),
        Pair(name: "帯のボタンの文字", front: AppPalette.onHeader, back: AppPalette.headerButton),
        Pair(name: "言えた単語/札", front: AppPalette.hit, back: AppPalette.card),
        Pair(name: "落ちた単語", front: AppPalette.ink, back: AppPalette.missWash),
        Pair(name: "録音中の絵", front: AppPalette.onBlue, back: AppPalette.recording),
        Pair(name: "80 点以上の棒/帯", front: AppPalette.gold, back: AppPalette.header, minimum: 3),
        Pair(name: "マイク/地", front: AppPalette.blue, back: AppPalette.page, minimum: 3),
        Pair(name: "録音中のマイク/地", front: AppPalette.recording, back: AppPalette.page, minimum: 3),
    ]

    @Test(arguments: pairs) func 文字は地の上で読める(pair: Pair) {
        #expect(Self.contrast(pair.front.light, pair.back.light) >= pair.minimum)
        #expect(Self.contrast(pair.front.dark, pair.back.dark) >= pair.minimum)
    }

    @Test func 白と黒の比は21() {
        #expect(abs(Self.contrast(0xFFFFFF, 0x000000) - 21) < 0.01)
    }

    private static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    private static func luminance(_ hex: UInt32) -> Double {
        func linear(_ shift: UInt32) -> Double {
            let value = Double((hex >> shift) & 0xFF) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0)
    }
}
