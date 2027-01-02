import SwiftUI

/// 画面の色 1 つ分。明るい表示と暗い表示の値を組で持つ（見やすさの比をテストで確かめられるように数で持つ）
struct Tone: Equatable, Sendable {
    let light: UInt32
    let dark: UInt32

    init(light: UInt32, dark: UInt32) {
        self.light = light
        self.dark = dark
    }

    /// 明るい表示でも暗い表示でも同じ色
    init(_ both: UInt32) {
        self.init(light: both, dark: both)
    }

    var color: Color {
        let (light, dark) = (light, dark)
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }

    /// 表示を指定して決めた色。まわりの表示の切り替えに引きずられたくない場所で使う
    func color(in scheme: ColorScheme) -> Color {
        Color(uiColor: UIColor(hex: scheme == .dark ? dark : light))
    }
}

/// アプリの色はここだけで決める。元はアイコン（青い地・白い吹き出し・青いダンベル）。
/// 画面には `Color.blue` や `.secondary` を直接書かない
enum AppPalette {
    /// 画面の地
    static let page = Tone(light: 0xE8EFFC, dark: 0x0C1424)
    /// 地の上に置く札
    static let card = Tone(light: 0xFFFFFF, dark: 0x1A2640)
    static let ink = Tone(light: 0x0E1C3F, dark: 0xF0F4FF)
    /// 補助の文字
    static let inkSoft = Tone(light: 0x52607F, dark: 0xAEBBD6)
    /// 押せる文字と絵
    static let accentText = Tone(light: 0x1F5FE0, dark: 0x9DBCFF)

    /// 主役の青。マイクと、次へ進むボタン
    static let blue = Tone(0x1F5FE0)
    static let onBlue = Tone(0xFFFFFF)
    /// マイクのまわりの輪
    static let halo = Tone(light: 0xCFDDF9, dark: 0x1C3160)

    /// 上の帯（レベルの札）
    static let header = Tone(light: 0x1F5FE0, dark: 0x1B49AD)
    /// 帯の中の小さいボタン
    static let headerButton = Tone(light: 0x164AB5, dark: 0x143A8C)
    static let onHeader = Tone(0xFFFFFF)
    static let onHeaderSoft = Tone(0xE3ECFF)
    /// 80 点に届かなかった回の棒
    static let barLow = Tone(0x8FB0F5)
    /// 80 点以上の棒と、超えた文の丸
    static let gold = Tone(0xFFD84A)

    /// 伏せた単語の枠
    static let slot = Tone(light: 0xE8EFFC, dark: 0x26365A)
    static let slotLine = Tone(light: 0xB9CCF5, dark: 0x4A5F92)

    /// 言えた単語
    static let hit = Tone(light: 0x0B7A4B, dark: 0x76DCA9)
    /// 落ちた単語の地と下線
    static let missWash = Tone(light: 0xFFD9CD, dark: 0x66301F)
    static let missLine = Tone(0xFF6B45)

    /// 録音中
    static let recording = Tone(0xD23A1C)
    static let recordingHalo = Tone(light: 0xFFD0C4, dark: 0x5A2A1D)
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
