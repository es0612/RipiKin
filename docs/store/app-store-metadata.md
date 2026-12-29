# リピ筋: App Store に出す文と申告の下書き

- 作った日: 2026-12-22（下書き。shinya の OK の後に ASC へ入れる）
- 元にしたもの: main の PR #13 までのコードと `docs/concept.md`

## 1. 名前・サブタイトル・カテゴリ

| 項目 | 案 | 字数の上限 |
| --- | --- | --- |
| 名前 | リピ筋 - 英語リピート練習 | 30 |
| サブタイトル | 聞いて、まねして、すぐ採点 | 30 |
| 1 番目のカテゴリ | 教育 | — |
| 2 番目のカテゴリ | 仕事効率化 | — |
| 価格 | 無料（広告・課金なし） | — |
| 端末 | iPhone だけ | — |

名前は 2026-12-22 に ASC へ登録済み（Apple ID 6850678453）。

## 2. プロモーション用テキスト（170 字まで）

英語のリピート問題だけを、1 文 30 秒でぐるぐる回すアプリです。採点もレベル上げもアプリにおまかせ。英会話レッスンの前の 5 分にも使えます。

## 3. 説明文（4000 字まで）

「後半を聞いているうちに、前半を忘れてしまう」
英語のリピート問題（聞いた英文をそのまま言う問題）が苦手な人のための、練習アプリです。

【練習の流れ】
1. 英文が流れるので聞く（文字は出ません。「聞く」「ゆっくり」で聞き直せ、「意味を見る」で日本語の意味を出せます）
2. ボタンを押したまま、そのまままねする
3. 指を離すと採点。言えた単語は緑、落ちた単語は赤で出ます

【前半を忘れる人のための「区切って練習」】
長い文がうまく言えなかったら、前から 1 区切りずつ伸ばして、全文まで進めます。

【レベルはアプリが決めます】
・3 語の短い文から、15 語以上の長い文まで 6 段階
・できるようになったら自動で上がり、難しすぎたら自動で戻ります
・言えなかった文は、少しあとにもう一度出ます

【レッスン前 5 分】
英会話レッスンの直前に、短めの文だけを 5 分。最後に「今日つまずいた文」を 1 つ出すので、そのままレッスンで使えます。

【知っておいてほしいこと】
・採点は、単語が言えたかどうかを見ます。発音の細かさは見ません
・マイクと音声認識の許可が要ります
・例文は 120 文で、すべてこのアプリのために作りました
・広告、アプリ内課金、アカウント登録はありません

## 4. キーワード（100 字まで、カンマ区切り）

英会話,スピーキング,リスニング,シャドーイング,発話,音読,聞き取り,英文,暗唱,瞬間英作文,面接,試験対策,レッスン,初心者,やり直し

（試験の名前は他社の商標なので入れない）

## 5. 年齢区分の質問の答え（案）

暴力・性的な内容・ギャンブルなど、Web の自由な閲覧、ユーザー同士のやりとり、広告、課金は、どれも「なし」。見込みは 4+。

## 6. App のプライバシー（栄養ラベル）

- 「データを収集していない」を選ぶ案。点数や進み具合は端末の中（UserDefaults）だけにあり、開発者には何も届かない
- まねした声は録音として残さない。文字にするのは iOS の音声認識で、端末内の認識が使える端末では外に送らない。使えない端末では、Apple の音声認識サービスに送られる（`SystemSpeechListener`）
- 端末内の認識が使えない場合の Apple への送信は、申告しなくてよい（2026-12-22 に [Apple の説明](https://developer.apple.com/support/app-privacy-on-the-app-store) で確認: Apple のフレームワークやサービスを使うとき、開発者が申告するのは自分が集めるデータで、Apple が集めるデータは開発者の申告の対象ではない。音声認識を名指しした記述は無い）。声の扱いはポリシーの 1 章に書く

## 7. URL

| 項目 | URL | 状態 |
| --- | --- | --- |
| サポート | https://es0612.github.io/ripikin/ | 2026-12-22 に公開 |
| プライバシーポリシー | https://es0612.github.io/ripikin/privacy-policy.html | 同上 |

元のファイルは `docs/store/site/`。直すときはここを直し、公開リポ es0612.github.io の `ripikin/` に同じものを置く。

## 8. 審査のためのメモ（App Review に見せる文）

ログインは不要です。起動すると英文の読み上げが始まります。「押したまま話す」を押すと、最初だけマイクと音声認識の許可を聞かれます。許可したあと、ボタンを押したまま聞いた英文を言い、指を離すと採点します。緑の単語が言えた単語、赤の単語が落ちた単語です。
聞き取りは iOS の音声認識（Speech フレームワーク）を使い、録音は保存しません。

No sign-in is required. An English sentence is read aloud on launch. Press the blue microphone button; on first use, allow microphone and speech recognition access. Then press and hold the button while you repeat the sentence, and release it to get a score (green = said, red = missed). Speech is transcribed with Apple's Speech framework, and no audio is stored.

### 2026-12-25 の問い合わせ（Guideline 2.1 Information Needed）への返事（2026-12-27 送信済み）

Apple から、新しいアプリの審査に要る情報として、実機の画面収録と 6 項目の説明を求められた。不具合の指摘ではない。返事に 44 秒の動画（ホーム画面から開き、2 文の採点まで）を付け、同じ文を審査メモにも足し、1.0 (3) のまま再提出した。再提出は、版のページの「審査内容を更新」を押してから「App Reviewに再提出」。

> Thank you for reviewing RipiKin (リピ筋). Here is the requested information.
>
> 1. Screen recording: attached. It was captured on a physical iPhone 16 Pro running iOS 27.3.1 and starts with launching the app. The learner's own voice is not audible in the recording because the iOS screen recorder captured only the app's sound. The app has no account registration, no user-generated content shared with others, and no paid content.
>
> 2. Purpose and audience: RipiKin is a practice app for Japanese speakers learning English who find "listen and repeat" questions difficult, where you hear a sentence once and say it back. Learners often forget the first half of a sentence while listening to the second half. The app reads a sentence aloud, listens to the learner repeat it, and shows which words were said and which were missed. It adjusts the difficulty automatically over six levels, and lets the learner build up a long sentence one chunk at a time.
>
> 3. How to use the main features: No login or sample files are needed.
> - Launch the app. An English sentence is read aloud automatically. The text is hidden on purpose.
> - Press the blue microphone button. On first use, allow microphone and speech recognition access.
> - Press and hold the button while repeating the sentence, then release it. The score appears, with spoken words in green and missed words in red.
> - "聞く" replays the sentence and "ゆっくり" replays it slowly.
> - "区切って練習" practices the sentence in chunks.
> - "レッスン前 5 分" starts a five-minute warm-up with shorter sentences.
>
> 4. External services: The app uses only Apple frameworks: Speech for transcription and AVFoundation for text-to-speech. Recognition runs on device when supported; otherwise Apple's speech recognition service is used. There are no third-party SDKs, servers, analytics, payment processors, or AI services. Audio is not stored.
>
> 5. Regional differences: None. The features and content are the same in every region where the app is available. The interface is in Japanese and the practice sentences are in English.
>
> 6. Regulated industry or protected material: Not applicable. All 120 practice sentences were created for this app.
>
> 7. In-App Purchase: None. The app is free and has no ads.

## 9. 配信の設定（案）

| 項目 | 案 |
| --- | --- |
| 配信する国 | すべての国と地域（画面は日本語だけ） |
| 公開のしかた | 審査に通った後、手動で公開 |
| 第三者のコンテンツ | 含まない（例文は 120 文とも自作） |
| ビルド | 1.0 (3)（「押している間だけ録音」の版。2026-12-25 に shinya が iPhone で確認） |
| スクリーンショット | 1.0 は `docs/store/screenshots/raw/` の 4 枚（6.9 インチ、01 から 04 の順）。1.0.1 からは 10 章 |

## 10. 1.0.1 で入れるもの（2026-12-29、shinya の OK の後に ASC へ入れる）

新機能（What's New。絵文字は使えない）:

・Bluetooth のイヤホンをつないでいるとき、英文がイヤホンから聞こえるようにしました
・聞く前に「意味を見る」で、日本語の意味を出せるようにしました

| 項目 | 中身 |
| --- | --- |
| ビルド | 1.0.1 (4)（main の 3fce47b。イヤホンから聞こえることは 2026-12-29 に shinya が iPhone で確認） |
| 説明文 | 「練習の流れ」の 1 に「意味を見る」を足す（3 章） |
| スクリーンショット | 5 枚とも新しい画像に差し替え（`docs/store/screenshots/` の 01-listen〜05-warmup）。スクショそのままは使わない（2026-12-29 shinya）。1〜3 枚目は横に並ぶとダンベルが 1 本につながり、4〜5 枚目はレベルの階段がつながるので、順番を変えない |
| 公開のしかた | 審査に通った後、手動で公開（1.0 と同じ） |
| そのほか | 名前・サブタイトル・キーワード・年齢区分・プライバシーは変えない |

画像の作り直し方: 元のスクショは `docs/store/screenshots/raw/`、絵は `scripts/store-images/panels.html`、書き出しは `scripts/store-images/render.mjs`。
