import os

/// ログの入口。記録するのは、聞き取りの開始と結果・採点・エラーだけ（個々のタップは残さない）。
enum AppLog {
    private static let subsystem = "com.asapapalab.RipiKin"

    static let speech = Logger(subsystem: subsystem, category: "speech")
    static let practice = Logger(subsystem: subsystem, category: "practice")
}
