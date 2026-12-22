# リピ筋

英語のリピート問題（聞いた英文をそのまま言う問題）だけを練習する iOS アプリ。

聞く → まねして話す → すぐ点数、を 1 文 30 秒で回し、同じ文を繰り返し、できたらアプリが自動でレベルを上げる。

- コンセプト: [docs/concept.md](docs/concept.md)
- 試作（ブラウザで動く HTML）: [proto/2026-12-19-ripikin.html](proto/2026-12-19-ripikin.html)。試作のページは claude.ai の Artifact「リピ筋 試作」
- 出どころ: factory の試作（2026-12-19、Shinya の依頼）。台帳は automation-loop の `ledger/proto.jsonl`

## アプリ（`app/`）
- SwiftUI / iOS 17 以上 / iPhone のみ。Bundle ID は `com.asapapalab.RipiKin`
- `app/RipiKin.xcodeproj` は [XcodeGen](https://github.com/yonaskolb/XcodeGen) で `app/project.yml` から作っています。生成した pbxproj もコミットしているので、開くだけなら XcodeGen は要りません
- ターゲットやビルド設定を変えるときは `app/project.yml` を直してから作り直します（Xcode の画面で直した設定は、作り直すと消えます）

```bash
cd app && xcodegen generate
```

- `app/RipiKin/` と `app/RipiKinTests/` は file-system synchronized groups なので、新しい `.swift` はフォルダに置くだけでターゲットに入ります（作り直しは不要）
- マイク・音声認識の利用目的は `project.yml` の `INFOPLIST_KEY_*` に書いています（Info.plist のファイルは置かず、ビルド時に生成）

### テスト
ユニットテストは Swift Testing（`import Testing`）。

```bash
xcodebuild test -project app/RipiKin.xcodeproj -scheme RipiKin -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

### TestFlight へ上げる
`CURRENT_PROJECT_VERSION` を `app/project.yml` と pbxproj で上げてコミットしてから流します。上げたビルドは取り消せません。

```bash
SIM=<空いているシミュレータの UDID> scripts/testflight-upload.sh --dry-run   # テストと archive まで
SIM=<空いているシミュレータの UDID> scripts/testflight-upload.sh             # アップロードまで
```

2027 年 4 月からは iOS 27 SDK（Xcode 27）以降で作ったビルドしか上げられません。古い Xcode が選ばれているときは `DEVELOPER_DIR` で新しいものを指定します。

### ストア用のスクショの場面
Debug ビルドを `--screenshot=ready|result|chunk|warmup` を付けて起動すると、台本どおりに答えた画面が出ます（`app/RipiKin/ScreenshotScene.swift`。Release には入りません）。
