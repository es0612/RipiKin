<h1><a href="https://apps.apple.com/jp/app/id6850678453"><!-- 絵:hero --><picture><source media="(min-width: 481px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-narrow-dark.svg"><img src="docs/readme/hero-narrow-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-compact-dark.svg"><img src="docs/readme/hero-compact-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-mid-dark.svg"><img src="docs/readme/hero-mid-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 1265px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-dark.svg"><img src="docs/readme/hero-light.svg" align="absbottom" alt="リピ筋。聞いて、まねして、すぐ採点"></picture><!-- /絵 --></a></h1>

**リピ筋**: 英語のリピート問題（聞いた英文をそのまま言う問題）だけを練習する iOS アプリ。

聞く → まねして話す → すぐ点数、を 1 文 30 秒で回し、同じ文を繰り返し、できたらアプリが自動でレベルを上げる。

<p><a href="https://apps.apple.com/jp/app/id6850678453"><!-- 絵:store --><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/store-dark.svg"><img src="docs/readme/store-light.svg" align="absbottom" alt="App Store でリピ筋を見る"></picture><!-- /絵 --></a></p>

App Store: [リピ筋 - 英語リピート練習](https://apps.apple.com/jp/app/id6850678453)（無料。広告とアプリ内課金はありません。iPhone、iOS 17 以上）

[練習の流れ](#flow) ／ [区切って練習](#chunk) ／ [レベル](#levels) ／ [開発メモ](#dev)

<h2><a id="flow"></a><!-- 絵:h-flow --><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/h-flow-dark.svg"><img src="docs/readme/h-flow-light.svg" align="absbottom" alt="練習の流れ"></picture><!-- /絵 --></h2>

英文が流れるので聞いて、ボタンを押したまま、そのまままねします。指を離すとすぐ採点です。見るのは単語が言えたかどうかで、発音の細かさは見ません。

<p><!-- 絵:flow --><picture><source media="(min-width: 481px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/flow-narrow-dark.svg"><img src="docs/readme/flow-narrow-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/flow-compact-dark.svg"><img src="docs/readme/flow-compact-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/flow-mid-dark.svg"><img src="docs/readme/flow-mid-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 1265px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/flow-dark.svg"><img src="docs/readme/flow-light.svg" align="absbottom" alt="1. 聞く: 英文が流れます。文字は出ません。2. まねする: ボタンを押したまま、そのまま言うだけ。3. すぐ採点: 言えた単語は緑、落ちた単語は赤"></picture><!-- /絵 --></p>

<h2><a id="chunk"></a><!-- 絵:h-chunk --><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/h-chunk-dark.svg"><img src="docs/readme/h-chunk-light.svg" align="absbottom" alt="長い文は、区切って伸ばす"></picture><!-- /絵 --></h2>

後半を聞いているうちに前半を忘れてしまう人のための「区切って練習」です。うまく言えなかった長い文を、前から少しずつ伸ばして、全文まで進めます。

<p><!-- 絵:chunk --><picture><source media="(min-width: 481px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/chunk-narrow-dark.svg"><img src="docs/readme/chunk-narrow-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/chunk-compact-dark.svg"><img src="docs/readme/chunk-compact-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/chunk-mid-dark.svg"><img src="docs/readme/chunk-mid-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 1265px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/chunk-dark.svg"><img src="docs/readme/chunk-light.svg" align="absbottom" alt="1. The new project will start だけを言う。2. うしろに at the beginning of next month を足して、全文を言う"></picture><!-- /絵 --></p>

<h2><a id="levels"></a><!-- 絵:h-levels --><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/h-levels-dark.svg"><img src="docs/readme/h-levels-light.svg" align="absbottom" alt="レベルはアプリにおまかせ"></picture><!-- /絵 --></h2>

3 語の短い文から 15 語以上の長い文まで、6 段階です。できるようになったら自動で上がり、難しすぎたら自動で戻ります。例文は 120 文で、すべてこのアプリのために作りました。

<p><!-- 絵:levels --><picture><source media="(min-width: 481px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/levels-narrow-dark.svg"><img src="docs/readme/levels-narrow-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/levels-compact-dark.svg"><img src="docs/readme/levels-compact-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/levels-mid-dark.svg"><img src="docs/readme/levels-mid-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 1265px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/levels-dark.svg"><img src="docs/readme/levels-light.svg" align="absbottom" alt="Lv1 は 3〜4 語、Lv2 は 5〜6 語、Lv3 は 7〜8 語、Lv4 は 9〜11 語、Lv5 は 12〜14 語、Lv6 は 15 語〜。ダンベルがレベルを上がったり、1 つ下がったりする"></picture><!-- /絵 --></p>

<h2><a id="dev"></a>開発メモ</h2>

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

### この README の絵
絵は `scripts/readme-images/gen.mjs` が作ります。SVG は手で直さず、文や数字は `gen.mjs` の `DATA` を直して流します（`docs/readme/` の SVG と、この README の絵のタグが入れ替わります）。

```bash
npm i --no-save opentype.js @expo-google-fonts/m-plus-rounded-1c && node scripts/readme-images/gen.mjs
```
