/// 例文（すべて自作）。まずは試作（proto/2026-12-19-ripikin.html）の 44 文。#5 で増やす。
/// 最高点や再出題は id で保存しているので、id は変えない・使い回さない。
enum SentenceBank {
    static let all: [PracticeSentence] = [
        PracticeSentence(
            id: "L1-01",
            level: 1,
            english: "I like coffee.",
            japanese: "コーヒーが好きです。"
        ),
        PracticeSentence(
            id: "L1-02",
            level: 1,
            english: "It is cold today.",
            japanese: "今日は寒いです。"
        ),
        PracticeSentence(
            id: "L1-03",
            level: 1,
            english: "Where is the station?",
            japanese: "駅はどこですか？"
        ),
        PracticeSentence(
            id: "L1-04",
            level: 1,
            english: "I am very tired.",
            japanese: "とても疲れています。"
        ),
        PracticeSentence(
            id: "L1-05",
            level: 1,
            english: "Can you help me?",
            japanese: "手伝ってもらえますか？"
        ),
        PracticeSentence(
            id: "L1-06",
            level: 1,
            english: "She has two cats.",
            japanese: "彼女は猫を 2 匹飼っています。"
        ),
        PracticeSentence(
            id: "L1-07",
            level: 1,
            english: "This is my bag.",
            japanese: "これは私のかばんです。"
        ),
        PracticeSentence(
            id: "L1-08",
            level: 1,
            english: "We are late again.",
            japanese: "また遅刻だ。"
        ),
        PracticeSentence(
            id: "L2-01",
            level: 2,
            english: "I get up at six every day.",
            japanese: "毎日 6 時に起きます。"
        ),
        PracticeSentence(
            id: "L2-02",
            level: 2,
            english: "Could you say that again?",
            japanese: "もう一度言ってもらえますか？"
        ),
        PracticeSentence(
            id: "L2-03",
            level: 2,
            english: "My son likes playing soccer.",
            japanese: "息子はサッカーをするのが好きです。"
        ),
        PracticeSentence(
            id: "L2-04",
            level: 2,
            english: "Let's have lunch together tomorrow.",
            japanese: "明日一緒にお昼を食べよう。"
        ),
        PracticeSentence(
            id: "L2-05",
            level: 2,
            english: "The meeting starts at ten.",
            japanese: "会議は 10 時に始まります。"
        ),
        PracticeSentence(
            id: "L2-06",
            level: 2,
            english: "I forgot my phone at home.",
            japanese: "スマホを家に忘れました。"
        ),
        PracticeSentence(
            id: "L2-07",
            level: 2,
            english: "How long does it take?",
            japanese: "どのくらいかかりますか？"
        ),
        PracticeSentence(
            id: "L2-08",
            level: 2,
            english: "He is reading a book now.",
            japanese: "彼は今、本を読んでいます。"
        ),
        PracticeSentence(
            id: "L3-01",
            level: 3,
            english: "I usually take the train to work.",
            japanese: "ふだんは電車で通勤しています。"
        ),
        PracticeSentence(
            id: "L3-02",
            level: 3,
            english: "Can you send me the file by Friday?",
            japanese: "金曜までにファイルを送ってもらえますか？"
        ),
        PracticeSentence(
            id: "L3-03",
            level: 3,
            english: "We went to the park last weekend.",
            japanese: "先週末、公園に行きました。"
        ),
        PracticeSentence(
            id: "L3-04",
            level: 3,
            english: "It started raining when I left the office.",
            japanese: "会社を出たときに雨が降り出しました。"
        ),
        PracticeSentence(
            id: "L3-05",
            level: 3,
            english: "My daughter wants to be a teacher.",
            japanese: "娘は先生になりたがっています。"
        ),
        PracticeSentence(
            id: "L3-06",
            level: 3,
            english: "I'm not sure what time it starts.",
            japanese: "何時に始まるのか、よく分かりません。"
        ),
        PracticeSentence(
            id: "L3-07",
            level: 3,
            english: "Please call me when you get there.",
            japanese: "着いたら電話してください。"
        ),
        PracticeSentence(
            id: "L3-08",
            level: 3,
            english: "There are too many people in this store.",
            japanese: "この店は人が多すぎます。"
        ),
        PracticeSentence(
            id: "L4-01",
            level: 4,
            english: "I have been working here for about five years.",
            japanese: "ここで 5 年ほど働いています。"
        ),
        PracticeSentence(
            id: "L4-02",
            level: 4,
            english: "If it rains tomorrow, we will stay at home.",
            japanese: "明日雨なら家にいます。"
        ),
        PracticeSentence(
            id: "L4-03",
            level: 4,
            english: "Could you tell me how to get to the hospital?",
            japanese: "病院への行き方を教えてもらえますか？"
        ),
        PracticeSentence(
            id: "L4-04",
            level: 4,
            english: "The new project will start at the beginning of next month.",
            japanese: "新しいプロジェクトは来月の初めに始まります。"
        ),
        PracticeSentence(
            id: "L4-05",
            level: 4,
            english: "I didn't have time to eat breakfast this morning.",
            japanese: "今朝は朝ごはんを食べる時間がありませんでした。"
        ),
        PracticeSentence(
            id: "L4-06",
            level: 4,
            english: "She asked me to check the report before the meeting.",
            japanese: "会議の前に報告書を確認するよう、彼女に頼まれました。"
        ),
        PracticeSentence(
            id: "L4-07",
            level: 4,
            english: "We need to decide which plan is better for the team.",
            japanese: "チームにとってどの案がよいか決める必要があります。"
        ),
        PracticeSentence(
            id: "L4-08",
            level: 4,
            english: "My kids always wake up earlier than I do on weekends.",
            japanese: "週末、子どもたちはいつも私より早く起きます。"
        ),
        PracticeSentence(
            id: "L5-01",
            level: 5,
            english: "I was going to call you, but I got busy with work.",
            japanese: "電話するつもりだったけど、仕事で忙しくなってしまった。"
        ),
        PracticeSentence(
            id: "L5-02",
            level: 5,
            english: "The store on the corner has been closed since last summer.",
            japanese: "角の店は去年の夏から閉まっています。"
        ),
        PracticeSentence(
            id: "L5-03",
            level: 5,
            english: "If you have any questions, please feel free to ask me anytime.",
            japanese: "質問があれば、いつでも気軽に聞いてください。"
        ),
        PracticeSentence(
            id: "L5-04",
            level: 5,
            english: "It took me two hours to finish the report that my boss asked for.",
            japanese: "上司に頼まれた報告書を仕上げるのに 2 時間かかりました。"
        ),
        PracticeSentence(
            id: "L5-05",
            level: 5,
            english: "We should leave a little earlier because the roads are crowded in the morning.",
            japanese: "朝は道が混むので、少し早めに出たほうがいい。"
        ),
        PracticeSentence(
            id: "L5-06",
            level: 5,
            english: "He told me that the meeting had been moved to Thursday afternoon.",
            japanese: "会議は木曜の午後に移ったと彼が教えてくれた。"
        ),
        PracticeSentence(
            id: "L6-01",
            level: 6,
            english: "I would really appreciate it if you could send me the updated schedule by the end of the day.",
            japanese: "今日中に最新の予定表を送っていただけると、とても助かります。"
        ),
        PracticeSentence(
            id: "L6-02",
            level: 6,
            english: "The number of people working from home has increased a lot over the past few years.",
            japanese: "在宅で働く人の数は、ここ数年で大きく増えました。"
        ),
        PracticeSentence(
            id: "L6-03",
            level: 6,
            english: "Before we make a final decision, I think we should listen to what the customers are saying.",
            japanese: "最終決定の前に、お客さんの声を聞くべきだと思います。"
        ),
        PracticeSentence(
            id: "L6-04",
            level: 6,
            english: "Although the weather was terrible, many families came to the event and enjoyed the food.",
            japanese: "天気はひどかったが、多くの家族がイベントに来て食事を楽しんだ。"
        ),
        PracticeSentence(
            id: "L6-05",
            level: 6,
            english: "She has been studying English every morning before work, and her speaking has improved a lot.",
            japanese: "彼女は毎朝出勤前に英語を勉強していて、話す力がとても伸びた。"
        ),
        PracticeSentence(
            id: "L6-06",
            level: 6,
            english: "When I was a child, my father used to take me fishing at the lake near our house.",
            japanese: "子どもの頃、父はよく家の近くの湖に釣りに連れて行ってくれた。"
        )
    ]
}
