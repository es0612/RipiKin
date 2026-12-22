import Foundation

/// 例文（すべて自作。教材や試験問題の文は使わない）。区切りは `|`（前から意味のまとまりごと）。
/// 最高点や再出題は id で保存しているので、id は変えない・使い回さない。足すときは各レベルの後ろに足す。
/// 数は 20 以下の単語で書く（21 以上や時刻は、認識の返す数字と一致せず減点されうる。#10）。
enum SentenceBank {
    static let all: [PracticeSentence] = level1 + level2 + level3 + level4 + level5 + level6

    private static func make(_ id: String, level: Int, _ english: String, _ japanese: String) -> PracticeSentence {
        let chunks = english.components(separatedBy: " | ")
        return PracticeSentence(id: id, level: level, chunks: chunks, japanese: japanese)
    }

    private static let level1: [PracticeSentence] = [
        make("L1-01", level: 1, "I like coffee.", "コーヒーが好きです。"),
        make("L1-02", level: 1, "It is cold today.", "今日は寒いです。"),
        make("L1-03", level: 1, "Where is the station?", "駅はどこですか？"),
        make("L1-04", level: 1, "I am very tired.", "とても疲れています。"),
        make("L1-05", level: 1, "Can you help me?", "手伝ってもらえますか？"),
        make("L1-06", level: 1, "She has two cats.", "彼女は猫を 2 匹飼っています。"),
        make("L1-07", level: 1, "This is my bag.", "これは私のかばんです。"),
        make("L1-08", level: 1, "We are late again.", "また遅刻だ。"),
        make("L1-09", level: 1, "I need some water.", "水が欲しいです。"),
        make("L1-10", level: 1, "Open the window, please.", "窓を開けてください。"),
        make("L1-11", level: 1, "He is my brother.", "彼は私の兄です。"),
        make("L1-12", level: 1, "What time is it?", "今、何時ですか？"),
        make("L1-13", level: 1, "I lost my key.", "鍵をなくしました。"),
        make("L1-14", level: 1, "They live in Osaka.", "彼らは大阪に住んでいます。"),
        make("L1-15", level: 1, "Please wait here.", "ここで待ってください。"),
        make("L1-16", level: 1, "Dinner is almost ready.", "夕食がもうすぐできます。"),
        make("L1-17", level: 1, "Do you like music?", "音楽は好きですか？"),
        make("L1-18", level: 1, "The baby is sleeping.", "赤ちゃんは寝ています。"),
        make("L1-19", level: 1, "I will call you.", "電話しますね。"),
        make("L1-20", level: 1, "That sounds like fun.", "それは楽しそうですね。")
    ]

    private static let level2: [PracticeSentence] = [
        make("L2-01", level: 2, "I usually get up | at six.", "ふだんは 6 時に起きます。"),
        make("L2-02", level: 2, "Could you say that | again?", "もう一度言ってもらえますか？"),
        make("L2-03", level: 2, "My son likes | playing soccer.", "息子はサッカーをするのが好きです。"),
        make("L2-04", level: 2, "Let's have lunch | together tomorrow.", "明日一緒にお昼を食べよう。"),
        make("L2-05", level: 2, "The meeting starts | at ten.", "会議は 10 時に始まります。"),
        make("L2-06", level: 2, "I forgot my phone | at home.", "スマホを家に忘れました。"),
        make("L2-07", level: 2, "How long does it | take?", "どのくらいかかりますか？"),
        make("L2-08", level: 2, "He is reading | a book now.", "彼は今、本を読んでいます。"),
        make("L2-09", level: 2, "We usually eat dinner | at home.", "ふだんは家で夕食を食べます。"),
        make("L2-10", level: 2, "Can I borrow | your umbrella today?", "今日、傘を借りてもいいですか？"),
        make("L2-11", level: 2, "The bus was late | this morning.", "今朝はバスが遅れました。"),
        make("L2-12", level: 2, "She bought a gift | for me.", "彼女は私にプレゼントを買ってくれました。"),
        make("L2-13", level: 2, "I want to go | home early.", "早く家に帰りたいです。"),
        make("L2-14", level: 2, "Please turn off | the lights.", "電気を消してください。"),
        make("L2-15", level: 2, "My daughter drew | a big elephant.", "娘が大きなゾウを描きました。"),
        make("L2-16", level: 2, "Where did you buy | that jacket?", "その上着はどこで買いましたか？"),
        make("L2-17", level: 2, "He cooks breakfast | every Sunday.", "彼は毎週日曜に朝食を作ります。"),
        make("L2-18", level: 2, "The children are playing | outside.", "子どもたちは外で遊んでいます。"),
        make("L2-19", level: 2, "I left my wallet | upstairs.", "財布を上の階に置いてきました。"),
        make("L2-20", level: 2, "Are you free | on Saturday afternoon?", "土曜の午後は空いていますか？")
    ]

    private static let level3: [PracticeSentence] = [
        make("L3-01", level: 3, "I usually take the train | to work.", "ふだんは電車で通勤しています。"),
        make("L3-02", level: 3, "Can you send me the file | by Friday?", "金曜までにファイルを送ってもらえますか？"),
        make("L3-03", level: 3, "We went to the park | last weekend.", "先週末、公園に行きました。"),
        make("L3-04", level: 3, "It started raining | when I left the office.", "会社を出たときに雨が降り出しました。"),
        make("L3-05", level: 3, "My daughter wants to be | a teacher.", "娘は先生になりたがっています。"),
        make("L3-06", level: 3, "I'm not sure | what time it starts.", "何時に始まるのか、よく分かりません。"),
        make("L3-07", level: 3, "Please call me | when you get there.", "着いたら電話してください。"),
        make("L3-08", level: 3, "There are too many people | in this store.", "この店は人が多すぎます。"),
        make("L3-09", level: 3, "I have to pick up my kids | today.", "今日は子どもたちを迎えに行かないといけません。"),
        make("L3-10", level: 3, "The coffee here is better | than mine.", "ここのコーヒーは私がいれるのよりおいしいです。"),
        make("L3-11", level: 3, "Do you know | where the nearest bank is?", "いちばん近い銀行がどこか知っていますか？"),
        make("L3-12", level: 3, "We are planning a trip | to the mountains.", "山への旅行を計画しています。"),
        make("L3-13", level: 3, "She was cooking | when the phone rang.", "電話が鳴ったとき、彼女は料理をしていました。"),
        make("L3-14", level: 3, "Would you like something | to drink first?", "先に何か飲みますか？"),
        make("L3-15", level: 3, "I will finish this work | before lunch.", "お昼前にこの仕事を終わらせます。"),
        make("L3-16", level: 3, "He never forgets | to lock the front door.", "彼は玄関の鍵をかけるのを絶対に忘れません。"),
        make("L3-17", level: 3, "My wife and I | both love old movies.", "妻も私も古い映画が大好きです。"),
        make("L3-18", level: 3, "You should take a break | after this meeting.", "この会議のあと、休憩したほうがいいですよ。"),
        make("L3-19", level: 3, "The library is closed | every Monday morning.", "図書館は毎週月曜の午前は閉まっています。"),
        make("L3-20", level: 3, "It is easy | to get lost around here.", "この辺りは道に迷いやすいです。")
    ]

    private static let level4: [PracticeSentence] = [
        make("L4-01", level: 4, "I have been working here | for about five years.", "ここで 5 年ほど働いています。"),
        make("L4-02", level: 4, "If it rains tomorrow, | we will stay at home.", "明日雨なら家にいます。"),
        make("L4-03", level: 4, "Could you tell me | how to get to the hospital?", "病院への行き方を教えてもらえますか？"),
        make("L4-04", level: 4, "The new project will start | at the beginning of next month.", "新しいプロジェクトは来月の初めに始まります。"),
        make("L4-05", level: 4, "I didn't have time | to eat breakfast this morning.", "今朝は朝ごはんを食べる時間がありませんでした。"),
        make("L4-06", level: 4, "She asked me | to check the report | before the meeting.", "会議の前に報告書を確認するよう、彼女に頼まれました。"),
        make("L4-07", level: 4, "We need to decide | which plan is better | for the team.", "チームにとってどの案がよいか決める必要があります。"),
        make("L4-08", level: 4, "My kids always wake up | earlier than I do | on weekends.", "週末、子どもたちはいつも私より早く起きます。"),
        make("L4-09", level: 4, "I was so tired | that I fell asleep on the sofa.", "とても疲れていて、ソファで寝てしまいました。"),
        make("L4-10", level: 4, "We moved to this town | when my son was a baby.", "息子が赤ちゃんのとき、この町に引っ越してきました。"),
        make("L4-11", level: 4, "Do you mind | if I open the window for a minute?", "少し窓を開けてもいいですか？"),
        make("L4-12", level: 4, "The train was so crowded | that I could not sit down.", "電車がとても混んでいて座れませんでした。"),
        make("L4-13", level: 4, "Please let me know | if you need any help tomorrow.", "明日手伝いが必要なら知らせてください。"),
        make("L4-14", level: 4, "He bought a new computer | because his old one broke.", "古いパソコンが壊れたので、彼は新しいのを買いました。"),
        make("L4-15", level: 4, "I am looking forward | to seeing you again next month.", "来月またお会いするのを楽しみにしています。"),
        make("L4-16", level: 4, "She learned how to swim | when she was four years old.", "彼女は 4 歳のときに泳げるようになりました。"),
        make("L4-17", level: 4, "The movie was much longer | than I expected it to be.", "映画は思っていたよりずっと長かったです。"),
        make("L4-18", level: 4, "You can use this room | until the next meeting starts.", "次の会議が始まるまで、この部屋を使えます。"),
        make("L4-19", level: 4, "My father taught me | how to ride a bike.", "父が自転車の乗り方を教えてくれました。"),
        make("L4-20", level: 4, "I will send you the photos | when I get home tonight.", "今夜家に着いたら写真を送ります。")
    ]

    private static let level5: [PracticeSentence] = [
        make("L5-01", level: 5, "I was going to call you, | but I got busy | with work.", "電話するつもりだったけど、仕事で忙しくなってしまった。"),
        make("L5-02", level: 5, "The old store on the corner | has been closed | since last summer.", "角の古い店は去年の夏から閉まっています。"),
        make("L5-03", level: 5, "If you have any questions, | please feel free | to ask me anytime.", "質問があれば、いつでも気軽に聞いてください。"),
        make("L5-04", level: 5, "It took me two hours | to finish the report | that my boss asked for.", "上司に頼まれた報告書を仕上げるのに 2 時間かかりました。"),
        make("L5-05", level: 5, "We should leave a little earlier | because the roads are crowded | in the morning.", "朝は道が混むので、少し早めに出たほうがいい。"),
        make("L5-06", level: 5, "He told me that | the meeting had been moved | to Thursday afternoon.", "会議は木曜の午後に移ったと彼が教えてくれた。"),
        make("L5-07", level: 5, "I forgot to bring my lunch, | so I bought a sandwich | near the office.", "お弁当を忘れたので、会社の近くでサンドイッチを買いました。"),
        make("L5-08", level: 5, "My son wants to know | why the sky turns red | in the evening.", "息子は夕方に空が赤くなる理由を知りたがっています。"),
        make("L5-09", level: 5, "Could you speak a little more slowly | so that I can take notes?", "メモを取れるように、もう少しゆっくり話していただけますか？"),
        make("L5-10", level: 5, "The restaurant was full, | so we had to wait outside | for twenty minutes.", "店が満席だったので、外で 20 分待たなければなりませんでした。"),
        make("L5-11", level: 5, "I try to go for a walk | every evening | after the kids fall asleep.", "子どもたちが寝たあと、毎晩散歩に行くようにしています。"),
        make("L5-12", level: 5, "She has worked for the same company | since she finished school | in Tokyo.", "彼女は東京の学校を出てから、ずっと同じ会社で働いています。"),
        make("L5-13", level: 5, "If we miss the last train, | we will have to take a taxi home.", "終電を逃したら、タクシーで帰るしかありません。"),
        make("L5-14", level: 5, "I cannot find the email | that you sent to me | late last week.", "先週の終わりにあなたが送ってくれたメールが見つかりません。"),
        make("L5-15", level: 5, "The doctor told me | to drink more water | and get enough sleep.", "もっと水を飲んで十分に寝るよう、医者に言われました。"),
        make("L5-16", level: 5, "We are thinking about | buying a bigger car | before the summer vacation.", "夏休みの前に、もっと大きい車を買おうかと考えています。"),
        make("L5-17", level: 5, "He was surprised to hear | that his team | had won the final game.", "自分のチームが決勝で勝ったと聞いて、彼は驚きました。"),
        make("L5-18", level: 5, "Please make sure | that all the windows are closed | before you leave.", "出る前に、窓が全部閉まっているか確かめてください。"),
        make("L5-19", level: 5, "My daughter practices the piano | for half an hour | before dinner every day.", "娘は毎日、夕食の前に 30 分ピアノを練習します。"),
        make("L5-20", level: 5, "I would like to change my appointment | from Tuesday to Friday, | if possible.", "できれば、予約を火曜から金曜に変えたいのですが。")
    ]

    private static let level6: [PracticeSentence] = [
        make("L6-01", level: 6, "I would really appreciate it | if you could send me the updated schedule | by the end of the day.", "今日中に最新の予定表を送っていただけると、とても助かります。"),
        make("L6-02", level: 6, "The number of people working from home | has increased a lot | over the past few years.", "在宅で働く人の数は、ここ数年で大きく増えました。"),
        make("L6-03", level: 6, "Before we make a final decision, | I think we should listen | to what the customers are saying.", "最終決定の前に、お客さんの声を聞くべきだと思います。"),
        make("L6-04", level: 6, "Although the weather was terrible, | many families came to the event | and enjoyed the food.", "天気はひどかったが、多くの家族がイベントに来て食事を楽しんだ。"),
        make("L6-05", level: 6, "She has been studying English | every morning before work, | and her speaking has improved a lot.", "彼女は毎朝出勤前に英語を勉強していて、話す力がとても伸びた。"),
        make("L6-06", level: 6, "When I was a child, | my father used to take me fishing | at the lake near our house.", "子どもの頃、父はよく家の近くの湖に釣りに連れて行ってくれた。"),
        make("L6-07", level: 6, "When I got to the airport, | I realized that I had left my passport | on the kitchen table.", "空港に着いて、パスポートを台所のテーブルに置いてきたことに気づきました。"),
        make("L6-08", level: 6, "The teacher asked the students | to write a short story | about something they did during the summer.", "先生は生徒たちに、夏にしたことについて短い話を書くように言いました。"),
        make("L6-09", level: 6, "Even though we practiced every day, | our team lost the first game | by only one point.", "毎日練習したのに、私たちのチームは初戦をたった 1 点差で落としました。"),
        make("L6-10", level: 6, "I am sorry for the late reply, | but I was away from my desk | for most of the day.", "返信が遅くてすみません。ほとんど一日、席を外していました。"),
        make("L6-11", level: 6, "If you take the first street on the left, | you will see the post office | next to a small park.", "最初の道を左に曲がると、小さな公園の隣に郵便局が見えます。"),
        make("L6-12", level: 6, "The company decided to delay the launch | because they found a serious problem | during the final test.", "最終テストで重大な問題が見つかったので、会社は発売を遅らせることにしました。"),
        make("L6-13", level: 6, "My grandmother still grows her own vegetables | and shares them | with everyone in the neighborhood.", "祖母は今も自分で野菜を育てて、近所のみんなに分けています。"),
        make("L6-14", level: 6, "I used to drink coffee at night, | but now I choose tea | because I sleep much better.", "以前は夜にコーヒーを飲んでいましたが、よく眠れるので今はお茶にしています。"),
        make("L6-15", level: 6, "Working from home saves me a lot of time, | but I sometimes miss | talking with my coworkers.", "在宅勤務は時間の節約になりますが、ときどき同僚と話せないのが寂しくなります。"),
        make("L6-16", level: 6, "She told us that the hotel was beautiful, | but the room was too small | for a family of five.", "ホテルはきれいだったけれど、5 人家族には部屋が狭すぎたと彼女は言っていました。"),
        make("L6-17", level: 6, "Could you please check | whether the documents I sent yesterday | have arrived at your office?", "昨日送った書類がそちらに届いているか、確認していただけますか？"),
        make("L6-18", level: 6, "The city is building a new bridge | so that people can cross the river | without driving through downtown.", "中心街を車で通らなくても川を渡れるように、市が新しい橋を造っています。"),
        make("L6-19", level: 6, "After the kids went to bed, | we finally had time | to sit down and talk about our plans.", "子どもたちが寝て、ようやく座って予定を話し合う時間ができました。"),
        make("L6-20", level: 6, "I think the best way to learn a language | is to use it a little | every single day.", "言葉を身につけるいちばんの方法は、毎日少しずつ使うことだと思います。")
    ]
}
