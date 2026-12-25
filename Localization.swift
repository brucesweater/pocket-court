import SwiftUI
import Combine   // required for @Published / ObservableObject

/// Supported interface languages. Kept as a plain Swift table rather than
/// .strings files so no extra Xcode project configuration is needed --
/// adding a language means adding a column below, nothing else.
enum Language: String, CaseIterable, Identifiable {
    case english    = "en"
    case chinese    = "zh"
    case japanese   = "ja"
    case spanish    = "es"
    case portuguese = "pt"

    var id: String { rawValue }

    /// Shown in the picker, always written in that language itself.
    var nativeName: String {
        switch self {
        case .english:    return "English"
        case .chinese:    return "中文"
        case .japanese:   return "日本語"
        case .spanish:    return "Español"
        case .portuguese: return "Português"
        }
    }

    var flag: String {
        switch self {
        case .english:    return "🇺🇸"
        case .chinese:    return "🇨🇳"
        case .japanese:   return "🇯🇵"
        case .spanish:    return "🇪🇸"
        case .portuguese: return "🇧🇷"
        }
    }

    /// Best guess from the device's preferred languages, used on first launch.
    static var deviceDefault: Language {
        for code in Locale.preferredLanguages {
            let prefix = String(code.prefix(2)).lowercased()
            if let match = Language(rawValue: prefix) { return match }
        }
        return .english
    }
}

/// Every piece of interface text in the app.
enum LocKey {
    case best, time, score
    case challenge, stop
    case timesUp, newBest
    case targetsSubtitle
    case playAgain, freePlay
    case language
    case effectSpeed, effectGoldRush
    case introTitle, introSubtitle, introButton
    case welcomeTitle, welcomeSubtitle, namePlaceholder, nameContinue
    case rankingTitle, rankingWorld, rankingYourBest, rankingNoScores
    case rankingSignedOut, rankingRankOf, rankingClose, rankingLoading
    case rankingOptedOut, rankingEnable, rankingDisable
    case consentTitle, consentIntro
    case consentPoint1, consentPoint2, consentPoint3
    case consentAccept, consentDecline, consentNote, consentPolicyLink
    case comboLabel
    case handbookTitle
    case hbHowTitle, hbHowBody
    case hbCourtsTitle, hbCourtsBody
    case hbGoalsTitle, hbGoalsBody
    case hbComboTitle, hbComboBody
    case hbRankingsTitle, hbRankingsBody
    case quote, quoteAuthor
    case onbSkip, onbNext, onbStart
    case onb1Title, onb1Body
    case onb2Title, onb2Body
    case onb3Title, onb3Body
    case onb4Title, onb4Body
}

@MainActor
final class Localizer: ObservableObject {

    @Published var language: Language {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey) }
    }

    private static let storageKey = "selectedLanguage"

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.storageKey),
           let lang = Language(rawValue: saved) {
            language = lang
        } else {
            language = Language.deviceDefault
        }
    }

    func t(_ key: LocKey) -> String {
        Self.table[key]?[language] ?? Self.table[key]?[.english] ?? ""
    }

    func ballName(_ kind: BallKind) -> String {
        Self.ballNames[kind]?[language] ?? kind.displayName
    }

    /// One-line description of a court, for the handbook.
    func courtDetail(_ kind: BallKind) -> String {
        Self.courtDetails[kind]?[language] ?? Self.courtDetails[kind]?[.english] ?? ""
    }

    /// Short name of a goal type.
    func goalName(_ variant: TargetVariant) -> String {
        Self.goalNames[key(variant)]?[language] ?? Self.goalNames[key(variant)]?[.english] ?? ""
    }

    /// One-line explanation of what a goal type does.
    func goalDetail(_ variant: TargetVariant) -> String {
        Self.goalDetails[key(variant)]?[language] ?? Self.goalDetails[key(variant)]?[.english] ?? ""
    }

    /// The goal tables are keyed by a short string rather than the enum itself,
    /// which keeps the dictionaries readable.
    private func key(_ variant: TargetVariant) -> String {
        switch variant {
        case .normal:    return "normal"
        case .smallGoal: return "small"
        case .bigGoal:   return "big"
        case .speedGoal: return "speed"
        case .bonusGoal: return "bonus"
        case .multiGoal: return "multi"
        case .timeGoal:  return "time"
        case .goldRush:  return "gold"
        case .goldToken: return "token"
        }
    }

    // MARK: - Interface strings

    private static let table: [LocKey: [Language: String]] = [
        .best: [
            .english: "BEST", .chinese: "最佳", .japanese: "ベスト",
            .spanish: "MEJOR", .portuguese: "MELHOR"
        ],
        .time: [
            .english: "TIME", .chinese: "时间", .japanese: "タイム",
            .spanish: "TIEMPO", .portuguese: "TEMPO"
        ],
        .score: [
            .english: "SCORE", .chinese: "得分", .japanese: "スコア",
            .spanish: "PUNTOS", .portuguese: "PONTOS"
        ],
        .challenge: [
            .english: "Challenge", .chinese: "挑战", .japanese: "チャレンジ",
            .spanish: "Desafío", .portuguese: "Desafio"
        ],
        .stop: [
            .english: "Stop", .chinese: "停止", .japanese: "やめる",
            .spanish: "Parar", .portuguese: "Parar"
        ],
        .timesUp: [
            .english: "Time's Up", .chinese: "时间到", .japanese: "タイムアップ",
            .spanish: "Se acabó", .portuguese: "Tempo esgotado"
        ],
        .newBest: [
            .english: "New Best!", .chinese: "新纪录！", .japanese: "自己ベスト！",
            .spanish: "¡Nuevo récord!", .portuguese: "Novo recorde!"
        ],
        .targetsSubtitle: [
            .english: "points in 60 seconds", .chinese: "60 秒内的得分",
            .japanese: "60秒でのスコア", .spanish: "puntos en 60 segundos",
            .portuguese: "pontos em 60 segundos"
        ],
        .playAgain: [
            .english: "Play Again", .chinese: "再玩一次", .japanese: "もう一度",
            .spanish: "Jugar otra vez", .portuguese: "Jogar de novo"
        ],
        .freePlay: [
            .english: "Free Play", .chinese: "自由模式", .japanese: "フリープレイ",
            .spanish: "Juego libre", .portuguese: "Jogo livre"
        ],
        .language: [
            .english: "Language", .chinese: "语言", .japanese: "言語",
            .spanish: "Idioma", .portuguese: "Idioma"
        ],
        .effectSpeed: [
            .english: "SPEED", .chinese: "加速", .japanese: "スピード",
            .spanish: "VELOCIDAD", .portuguese: "VELOCIDADE"
        ],
        .effectGoldRush: [
            .english: "GOLD RUSH 2×", .chinese: "淘金热 2×", .japanese: "ゴールドラッシュ 2×",
            .spanish: "FIEBRE DEL ORO 2×", .portuguese: "FEBRE DO OURO 2×"
        ],
        .introTitle: [
            .english: "Goals on this court", .chinese: "本场地的目标",
            .japanese: "このコートのゴール", .spanish: "Objetivos en esta pista",
            .portuguese: "Alvos nesta quadra"
        ],
        .introSubtitle: [
            .english: "Roll the ball into them before time runs out.",
            .chinese: "在时间结束前把球滚进去。",
            .japanese: "時間切れになる前にボールを入れよう。",
            .spanish: "Haz rodar la bola hasta ellos antes de que acabe el tiempo.",
            .portuguese: "Role a bola até eles antes que o tempo acabe."
        ],
        .introButton: [
            .english: "Got it", .chinese: "知道了", .japanese: "わかった",
            .spanish: "Entendido", .portuguese: "Entendi"
        ],
        .welcomeTitle: [
            .english: "Welcome to Pocket Court", .chinese: "欢迎来到 Pocket Court",
            .japanese: "Pocket Court へようこそ", .spanish: "Bienvenido a Pocket Court",
            .portuguese: "Bem-vindo ao Pocket Court"
        ],
        .welcomeSubtitle: [
            .english: "Pick a name for the leaderboards.",
            .chinese: "为排行榜取一个名字。",
            .japanese: "ランキング用の名前を決めよう。",
            .spanish: "Elige un nombre para las clasificaciones.",
            .portuguese: "Escolha um nome para os rankings."
        ],
        .namePlaceholder: [
            .english: "Your name", .chinese: "你的名字", .japanese: "あなたの名前",
            .spanish: "Tu nombre", .portuguese: "Seu nome"
        ],
        .nameContinue: [
            .english: "Continue", .chinese: "继续", .japanese: "つづける",
            .spanish: "Continuar", .portuguese: "Continuar"
        ],
        .rankingTitle: [
            .english: "Rankings", .chinese: "排行榜", .japanese: "ランキング",
            .spanish: "Clasificaciones", .portuguese: "Rankings"
        ],
        .rankingWorld: [
            .english: "World", .chinese: "全球", .japanese: "世界",
            .spanish: "Mundial", .portuguese: "Mundial"
        ],
        .rankingYourBest: [
            .english: "Your best", .chinese: "你的最佳", .japanese: "自己ベスト",
            .spanish: "Tu mejor", .portuguese: "Seu melhor"
        ],
        .rankingNoScores: [
            .english: "No scores yet. Play a challenge to get on the board.",
            .chinese: "还没有成绩，玩一局挑战就能上榜。",
            .japanese: "まだスコアがありません。チャレンジをプレイしよう。",
            .spanish: "Aún no hay puntuaciones. Juega un desafío para entrar.",
            .portuguese: "Ainda sem pontuações. Jogue um desafio para entrar."
        ],
        .rankingSignedOut: [
            .english: "Sign in to Game Center to see world rankings.",
            .chinese: "登录 Game Center 查看全球排名。",
            .japanese: "Game Center にサインインすると世界ランキングが見られます。",
            .spanish: "Inicia sesión en Game Center para ver la clasificación mundial.",
            .portuguese: "Entre no Game Center para ver o ranking mundial."
        ],
        .rankingRankOf: [
            .english: "of", .chinese: "共", .japanese: "人中",
            .spanish: "de", .portuguese: "de"
        ],
        .rankingClose: [
            .english: "Close", .chinese: "关闭", .japanese: "とじる",
            .spanish: "Cerrar", .portuguese: "Fechar"
        ],
        .rankingLoading: [
            .english: "Loading…", .chinese: "加载中…", .japanese: "読み込み中…",
            .spanish: "Cargando…", .portuguese: "Carregando…"
        ],
        .rankingOptedOut: [
            .english: "World rankings are turned off. Your best scores are kept on this device only.",
            .chinese: "全球排行榜已关闭，你的最佳成绩只保存在这台设备上。",
            .japanese: "世界ランキングはオフです。自己ベストはこの端末にのみ保存されます。",
            .spanish: "Las clasificaciones mundiales están desactivadas. Tus mejores puntuaciones se guardan solo en este dispositivo.",
            .portuguese: "Os rankings mundiais estão desativados. Suas melhores pontuações ficam só neste dispositivo."
        ],
        .rankingEnable: [
            .english: "Turn on world rankings",
            .chinese: "开启全球排行榜",
            .japanese: "世界ランキングをオンにする",
            .spanish: "Activar clasificaciones mundiales",
            .portuguese: "Ativar rankings mundiais"
        ],
        .rankingDisable: [
            .english: "Turn off world rankings",
            .chinese: "关闭全球排行榜",
            .japanese: "世界ランキングをオフにする",
            .spanish: "Desactivar clasificaciones mundiales",
            .portuguese: "Desativar rankings mundiais"
        ],

        // MARK: World-ranking consent (guideline 5.1.2)
        .consentTitle: [
            .english: "Join the world rankings?",
            .chinese: "要加入全球排行榜吗？",
            .japanese: "世界ランキングに参加しますか？",
            .spanish: "¿Unirse a las clasificaciones mundiales?",
            .portuguese: "Entrar nos rankings mundiais?"
        ],
        .consentIntro: [
            .english: "Pocket Court can compare your best run on each court against players around the world. This is completely optional.",
            .chinese: "Pocket Court 可以把你在每个场地的最佳成绩与全球玩家比较。这完全是可选的。",
            .japanese: "Pocket Court では、各コートの自己ベストを世界中のプレイヤーと比べられます。これは任意です。",
            .spanish: "Pocket Court puede comparar tu mejor ronda en cada pista con jugadores de todo el mundo. Es totalmente opcional.",
            .portuguese: "O Pocket Court pode comparar sua melhor rodada em cada quadra com jogadores do mundo inteiro. Isso é totalmente opcional."
        ],
        .consentPoint1: [
            .english: "If you say yes, your best score for each court is uploaded to Apple's Game Center and shown on a public leaderboard.",
            .chinese: "如果你同意，你在每个场地的最佳成绩会上传到 Apple 的 Game Center，并显示在公开排行榜上。",
            .japanese: "「はい」を選ぶと、各コートの自己ベストがAppleのGame Centerに送信され、公開ランキングに表示されます。",
            .spanish: "Si aceptas, tu mejor puntuación de cada pista se envía a Game Center de Apple y aparece en una clasificación pública.",
            .portuguese: "Se aceitar, sua melhor pontuação em cada quadra é enviada ao Game Center da Apple e aparece num ranking público."
        ],
        .consentPoint2: [
            .english: "Your Game Center nickname is shown next to that score, so other players can see it.",
            .chinese: "你的 Game Center 昵称会显示在成绩旁边，其他玩家可以看到。",
            .japanese: "スコアの横にはGame Centerのニックネームが表示され、ほかのプレイヤーからも見えます。",
            .spanish: "Tu apodo de Game Center aparece junto a esa puntuación, visible para otros jugadores.",
            .portuguese: "Seu apelido do Game Center aparece ao lado dessa pontuação, visível para outros jogadores."
        ],
        .consentPoint3: [
            .english: "If you say no, nothing is ever uploaded. The whole game still works and your best scores stay on this device.",
            .chinese: "如果你不同意，将不会上传任何内容。游戏依然完整可玩，最佳成绩只保存在这台设备上。",
            .japanese: "「いいえ」を選べば、何も送信されません。ゲームはすべて遊べ、自己ベストはこの端末に保存されます。",
            .spanish: "Si no aceptas, no se envía nada. El juego funciona igual y tus mejores puntuaciones se quedan en este dispositivo.",
            .portuguese: "Se recusar, nada é enviado. O jogo funciona normalmente e suas melhores pontuações ficam neste dispositivo."
        ],
        .consentAccept: [
            .english: "Yes, upload my scores",
            .chinese: "同意，上传我的成绩",
            .japanese: "はい、スコアを送信する",
            .spanish: "Sí, subir mis puntuaciones",
            .portuguese: "Sim, enviar minhas pontuações"
        ],
        .consentDecline: [
            .english: "No thanks, play offline",
            .chinese: "不用了，离线游玩",
            .japanese: "いいえ、オフラインで遊ぶ",
            .spanish: "No, gracias, jugar sin conexión",
            .portuguese: "Não, obrigado, jogar offline"
        ],
        .consentNote: [
            .english: "You can change this at any time from the rankings screen.",
            .chinese: "你可以随时在排行榜界面更改这个选择。",
            .japanese: "この設定はランキング画面でいつでも変更できます。",
            .spanish: "Puedes cambiarlo en cualquier momento desde la pantalla de clasificaciones.",
            .portuguese: "Você pode mudar isso a qualquer momento na tela de rankings."
        ],
        .consentPolicyLink: [
            .english: "Read the privacy policy",
            .chinese: "阅读隐私政策",
            .japanese: "プライバシーポリシーを読む",
            .spanish: "Leer la política de privacidad",
            .portuguese: "Ler a política de privacidade"
        ],

        .comboLabel: [
            .english: "COMBO", .chinese: "连击", .japanese: "コンボ",
            .spanish: "COMBO", .portuguese: "COMBO"
        ],
        .handbookTitle: [
            .english: "Handbook", .chinese: "手册", .japanese: "ハンドブック",
            .spanish: "Manual", .portuguese: "Manual"
        ],

        // MARK: Handbook — How to play
        .hbHowTitle: [
            .english: "How to Play", .chinese: "怎么玩", .japanese: "遊びかた",
            .spanish: "Cómo jugar", .portuguese: "Como jogar"
        ],
        .hbHowBody: [
            .english: """
            Tilt your phone and the ball rolls that way. Tilt harder and it rolls faster.

            Tap the button at the bottom to switch between six balls, each with its own court, weight and bounce.

            Free play has no timer — just a ball to fiddle with. Tap Challenge to start a 60-second run, steering the ball into as many goals as you can.
            """,
            .chinese: """
            倾斜手机，球就朝那个方向滚，倾斜得越厉害滚得越快。

            点击底部按钮可以切换六种球，每种球都有自己的场地、重量和弹性。

            自由模式没有计时，只是一个随便玩的球。点击「挑战」开始 60 秒的计时赛，把球滚进尽可能多的目标里。
            """,
            .japanese: """
            スマホを傾けると、その方向にボールが転がります。強く傾けるほど速くなります。

            下のボタンをタップすると、6種類のボールを切り替えられます。それぞれ専用のコート、重さ、弾みかたがあります。

            フリープレイに制限時間はなく、ただ転がして遊ぶモードです。「チャレンジ」を押すと60秒間の挑戦が始まり、できるだけ多くのゴールを狙います。
            """,
            .spanish: """
            Inclina el teléfono y la bola rueda en esa dirección. Cuanto más lo inclines, más rápido va.

            Pulsa el botón inferior para cambiar entre seis bolas, cada una con su pista, peso y rebote.

            El juego libre no tiene reloj: solo una bola con la que enredar. Pulsa Desafío para empezar una ronda de 60 segundos y meter la bola en tantos objetivos como puedas.
            """,
            .portuguese: """
            Incline o telefone e a bola rola nessa direção. Quanto mais inclinar, mais rápido ela vai.

            Toque no botão inferior para alternar entre seis bolas, cada uma com sua quadra, peso e quique.

            O jogo livre não tem cronômetro — é só uma bola para brincar. Toque em Desafio para começar uma rodada de 60 segundos e acertar quantos alvos conseguir.
            """
        ],

        // MARK: Handbook — Courts
        .hbCourtsTitle: [
            .english: "The Courts", .chinese: "六个场地", .japanese: "コート",
            .spanish: "Las pistas", .portuguese: "As quadras"
        ],
        .hbCourtsBody: [
            .english: "Each court keeps every goal type from the ones before it and adds its own. The further down the list you go, the busier the game gets.",
            .chinese: "每个场地都保留前面所有场地的目标类型，并加上自己的新类型。越往后，场面越热闹。",
            .japanese: "各コートは前のコートのゴールをすべて引き継ぎ、さらに独自のものが加わります。後半のコートほど賑やかになります。",
            .spanish: "Cada pista conserva todos los tipos de objetivo de las anteriores y añade el suyo. Cuanto más avanzas en la lista, más movida se vuelve.",
            .portuguese: "Cada quadra mantém todos os tipos de alvo das anteriores e adiciona o seu. Quanto mais avança na lista, mais agitado fica."
        ],

        // MARK: Handbook — Goals
        .hbGoalsTitle: [
            .english: "The Goals", .chinese: "目标类型", .japanese: "ゴールの種類",
            .spanish: "Los objetivos", .portuguese: "Os alvos"
        ],
        .hbGoalsBody: [
            .english: "Roll the ball into a goal to score it. Special goals appear at random and are worth more, or change the run entirely.",
            .chinese: "把球滚进目标即可得分。特殊目标随机出现，分值更高，或者会直接改变整局的节奏。",
            .japanese: "ボールをゴールに転がすと得点。特殊ゴールはランダムに現れ、高得点だったり展開を一変させたりします。",
            .spanish: "Haz rodar la bola hasta un objetivo para anotarlo. Los objetivos especiales aparecen al azar y valen más, o cambian la ronda por completo.",
            .portuguese: "Role a bola até um alvo para pontuar. Alvos especiais aparecem aleatoriamente e valem mais, ou mudam a rodada por completo."
        ],

        // MARK: Handbook — Combo
        .hbComboTitle: [
            .english: "Combos", .chinese: "连击", .japanese: "コンボ",
            .spanish: "Combos", .portuguese: "Combos"
        ],
        .hbComboBody: [
            .english: """
            Score again within 2 seconds and the chain continues. Every link adds 1 bonus point on top of the goal's own value.

            A chain of ordinary goals scores 1, then 2, then 3, then 4, and keeps climbing. Let 2 seconds pass without scoring and the chain resets to nothing.

            Long chains are worth far more than careful single shots. During Gold Rush, the combo bonus is doubled along with everything else.
            """,
            .chinese: """
            在 2 秒内再次得分，连击就会继续。每多一环，就在目标本身的分值上再加 1 分。

            普通目标的连击是 1 分、2 分、3 分、4 分，一路往上加。超过 2 秒没有得分，连击就会归零。

            长连击远比小心翼翼地单个得分划算。在淘金热期间，连击奖励也会一起翻倍。
            """,
            .japanese: """
            2秒以内にもう一度決めるとチェインが続きます。1つつながるごとに、ゴール本来の点数に加えて1点のボーナスが入ります。

            通常ゴールのチェインは1点、2点、3点、4点と伸び続けます。2秒間得点できないとチェインはリセットされます。

            長いチェインは、慎重に1つずつ決めるよりはるかに高得点です。ゴールドラッシュ中はコンボボーナスも2倍になります。
            """,
            .spanish: """
            Anota otra vez en 2 segundos y la cadena continúa. Cada eslabón suma 1 punto extra sobre el valor propio del objetivo.

            Una cadena de objetivos normales da 1, luego 2, luego 3, luego 4, y sigue subiendo. Si pasan 2 segundos sin anotar, la cadena vuelve a cero.

            Las cadenas largas valen mucho más que los tiros sueltos. Durante la Fiebre del oro, el bono de combo también se duplica.
            """,
            .portuguese: """
            Pontue de novo em 2 segundos e a corrente continua. Cada elo soma 1 ponto extra além do valor do próprio alvo.

            Uma corrente de alvos normais dá 1, depois 2, depois 3, depois 4, e continua subindo. Se passarem 2 segundos sem pontuar, a corrente zera.

            Correntes longas valem muito mais do que tiros isolados. Durante a Febre do ouro, o bônus de combo também dobra.
            """
        ],

        // MARK: Handbook — Rankings
        .hbRankingsTitle: [
            .english: "Rankings", .chinese: "排行榜", .japanese: "ランキング",
            .spanish: "Clasificaciones", .portuguese: "Rankings"
        ],
        .hbRankingsBody: [
            .english: "Every court has its own world leaderboard through Game Center, but only if you opt in. Nothing is uploaded unless you say yes, and you can turn it on or off at any time from the rankings screen. When it's on, your best run on each court is posted along with your Game Center nickname. Play offline and the score waits on your device until you're connected. With it off, the whole game still works and your bests stay local.",
            .chinese: "每个场地都有各自的 Game Center 全球排行榜，但只在你选择加入后才生效。未经你同意不会上传任何内容，你也可以随时在排行榜界面开启或关闭。开启后，你在每个场地的最佳成绩会连同 Game Center 昵称一起上传。离线时成绩会先留在设备上，联网后再提交。关闭时游戏依然完整可玩，最佳成绩只保存在本地。",
            .japanese: "各コートにGame Centerの世界ランキングがありますが、参加を選んだ場合のみです。同意しない限り何も送信されず、ランキング画面でいつでもオン・オフを切り替えられます。オンにすると、各コートの自己ベストがGame Centerのニックネームとともに送信されます。オフラインの場合は接続まで端末内で待機します。オフでもゲームはすべて遊べ、自己ベストは端末内に残ります。",
            .spanish: "Cada pista tiene su propia clasificación mundial mediante Game Center, pero solo si te apuntas. No se envía nada sin tu consentimiento, y puedes activarlo o desactivarlo cuando quieras desde la pantalla de clasificaciones. Con la opción activada, tu mejor ronda en cada pista se publica junto a tu apodo de Game Center. Si juegas sin conexión, la puntuación espera en el dispositivo. Desactivada, el juego funciona igual y tus mejores quedan en local.",
            .portuguese: "Cada quadra tem seu ranking mundial pelo Game Center, mas só se você optar por participar. Nada é enviado sem o seu consentimento, e você pode ativar ou desativar a qualquer momento na tela de rankings. Ativado, sua melhor rodada em cada quadra é enviada junto com seu apelido do Game Center. Offline, a pontuação espera no aparelho. Desativado, o jogo funciona igual e seus recordes ficam locais."
        ],

        // MARK: Handbook — Closing quote
        .quote: [
            .english: "Perfect thing starts nothing.",
            .chinese: "永远的不完美即为完美。",
            .japanese: "完璧を求めれば、何も始まらない。",
            .spanish: "Lo perfecto nunca empieza nada.",
            .portuguese: "O perfeito nunca começa nada."
        ],
        .quoteAuthor: [
            .english: "Bruce Gao", .chinese: "Bruce Gao", .japanese: "Bruce Gao",
            .spanish: "Bruce Gao", .portuguese: "Bruce Gao"
        ],

        // MARK: First-launch guide
        .onbSkip: [
            .english: "Skip", .chinese: "跳过", .japanese: "スキップ",
            .spanish: "Omitir", .portuguese: "Pular"
        ],
        .onbNext: [
            .english: "Next", .chinese: "下一步", .japanese: "つぎへ",
            .spanish: "Siguiente", .portuguese: "Avançar"
        ],
        .onbStart: [
            .english: "Get started", .chinese: "开始游戏", .japanese: "はじめる",
            .spanish: "Empezar", .portuguese: "Começar"
        ],
        .onb1Title: [
            .english: "Tilt to roll", .chinese: "倾斜滚动", .japanese: "傾けて転がす",
            .spanish: "Inclina para rodar", .portuguese: "Incline para rolar"
        ],
        .onb1Body: [
            .english: "Tip your phone and the ball rolls that way. The harder you tilt, the faster it goes.",
            .chinese: "倾斜手机，球就朝那个方向滚。倾斜得越厉害，滚得越快。",
            .japanese: "スマホを傾けると、その方向にボールが転がります。強く傾けるほど速くなります。",
            .spanish: "Inclina el teléfono y la bola rueda en esa dirección. Cuanto más la inclines, más rápido va.",
            .portuguese: "Incline o telefone e a bola rola nessa direção. Quanto mais inclinar, mais rápido ela vai."
        ],
        .onb2Title: [
            .english: "Six balls, six courts", .chinese: "六种球，六个场地",
            .japanese: "6つのボールとコート", .spanish: "Seis bolas, seis pistas",
            .portuguese: "Seis bolas, seis quadras"
        ],
        .onb2Body: [
            .english: "Tap the button at the bottom to switch. Each ball has its own weight, bounce and court.",
            .chinese: "点击底部按钮切换。每种球都有自己的重量、弹性和场地。",
            .japanese: "下のボタンで切り替えます。ボールごとに重さ・弾みかた・コートが違います。",
            .spanish: "Pulsa el botón inferior para cambiar. Cada bola tiene su peso, rebote y pista.",
            .portuguese: "Toque no botão inferior para alternar. Cada bola tem seu peso, quique e quadra."
        ],
        .onb3Title: [
            .english: "Challenge mode", .chinese: "挑战模式", .japanese: "チャレンジモード",
            .spanish: "Modo desafío", .portuguese: "Modo desafio"
        ],
        .onb3Body: [
            .english: "Race a 60-second clock. Roll into goals to score, and chain them within 2 seconds to build a combo worth bonus points.",
            .chinese: "挑战 60 秒计时。把球滚进目标得分，并在 2 秒内连续命中，就能积累连击获得额外分数。",
            .japanese: "60秒に挑戦。ゴールに転がして得点し、2秒以内に続けて決めるとコンボでボーナス点が入ります。",
            .spanish: "Corre contra 60 segundos. Anota en los objetivos y encadénalos en 2 segundos para sumar puntos extra.",
            .portuguese: "Corra contra 60 segundos. Pontue nos alvos e encadeie em 2 segundos para somar pontos extras."
        ],
        .onb4Title: [
            .english: "Rankings and handbook", .chinese: "排行榜与手册",
            .japanese: "ランキングと手引き", .spanish: "Rankings y manual",
            .portuguese: "Rankings e manual"
        ],
        .onb4Body: [
            .english: "You can choose to send your best run on each court to a world leaderboard — entirely up to you. The book button explains every goal type in detail.",
            .chinese: "你可以选择把每个场地的最佳成绩上传到全球排行榜，完全由你决定。手册按钮会详细介绍每种目标类型。",
            .japanese: "各コートの自己ベストを世界ランキングに送るかどうかは自由に選べます。本のボタンで各ゴールの詳細が読めます。",
            .spanish: "Puedes elegir enviar tu mejor ronda de cada pista a una clasificación mundial; tú decides. El botón del manual explica cada tipo de objetivo.",
            .portuguese: "Você pode escolher enviar sua melhor rodada de cada quadra para um ranking mundial — a decisão é sua. O botão do manual explica cada tipo de alvo."
        ]
    ]

    // MARK: - Ball names

    private static let ballNames: [BallKind: [Language: String]] = [
        .basketball: [
            .english: "Basketball", .chinese: "篮球", .japanese: "バスケ",
            .spanish: "Baloncesto", .portuguese: "Basquete"
        ],
        .soccer: [
            .english: "Soccer", .chinese: "足球", .japanese: "サッカー",
            .spanish: "Fútbol", .portuguese: "Futebol"
        ],
        .bowling: [
            .english: "Bowling", .chinese: "保龄球", .japanese: "ボウリング",
            .spanish: "Bolos", .portuguese: "Boliche"
        ],
        .tennis: [
            .english: "Tennis", .chinese: "网球", .japanese: "テニス",
            .spanish: "Tenis", .portuguese: "Tênis"
        ],
        .curling: [
            .english: "Curling", .chinese: "冰壶", .japanese: "カーリング",
            .spanish: "Curling", .portuguese: "Curling"
        ],
        // A personal name stays the same in every language.
        .custom: [
            .english: "Bruce Gao", .chinese: "Bruce Gao", .japanese: "Bruce Gao",
            .spanish: "Bruce Gao", .portuguese: "Bruce Gao"
        ]
    ]

    // MARK: - Court descriptions

    private static let courtDetails: [BallKind: [Language: String]] = [
        .basketball: [
            .english: "Where you learn the controls. Plain targets only, nothing special.",
            .chinese: "熟悉操作的地方，只有普通目标，没有特殊类型。",
            .japanese: "操作を覚えるためのコート。通常ゴールだけで、特殊ゴールはありません。",
            .spanish: "Donde aprendes los controles. Solo objetivos normales, nada especial.",
            .portuguese: "Onde você aprende os controles. Só alvos normais, nada especial."
        ],
        .soccer: [
            .english: "Light and quick. Adds small goals worth triple, and big goals that are hard to miss.",
            .chinese: "又轻又快。加入了三倍分值的小目标，以及几乎不会失手的大目标。",
            .japanese: "軽くて素早い。3倍得点のスモールゴールと、外しにくいビッグゴールが加わります。",
            .spanish: "Ligera y rápida. Añade objetivos pequeños que valen el triple y objetivos grandes difíciles de fallar.",
            .portuguese: "Leve e rápida. Adiciona alvos pequenos que valem o triplo e alvos grandes difíceis de errar."
        ],
        .bowling: [
            .english: "Heavy and slow to turn. Adds the speed goal, which makes the court feel steeper for five seconds.",
            .chinese: "沉重、难以转向。加入了加速目标，会让球场在五秒内变得更「陡」。",
            .japanese: "重くて曲がりにくい。5秒間コートが急になったように感じるスピードゴールが加わります。",
            .spanish: "Pesada y lenta de girar. Añade el objetivo veloz, que hace que la pista parezca más inclinada durante cinco segundos.",
            .portuguese: "Pesada e lenta para virar. Adiciona o alvo veloz, que deixa a quadra mais inclinada por cinco segundos."
        ],
        .tennis: [
            .english: "Light and bouncy. Adds bonus goals worth triple, and multi goals that put three targets out at once.",
            .chinese: "轻盈、弹性大。加入了三倍分值的奖励目标，以及一次出现三个的多重目标。",
            .japanese: "軽くてよく弾む。3倍得点のボーナスゴールと、3つ同時に出るマルチゴールが加わります。",
            .spanish: "Ligera y saltarina. Añade objetivos extra que valen el triple y objetivos múltiples que sacan tres a la vez.",
            .portuguese: "Leve e saltitante. Adiciona alvos bônus que valem o triplo e alvos múltiplos que colocam três de uma vez."
        ],
        .curling: [
            .english: "Glides almost forever on ice. Adds the rare time goal, which buys back three seconds.",
            .chinese: "在冰面上几乎滑不停。加入了稀有的加时目标，可以换回三秒钟。",
            .japanese: "氷の上をほとんど止まらずに滑ります。3秒を取り戻せるレアなタイムゴールが加わります。",
            .spanish: "Se desliza casi para siempre sobre hielo. Añade el raro objetivo de tiempo, que devuelve tres segundos.",
            .portuguese: "Desliza quase para sempre no gelo. Adiciona o raro alvo de tempo, que devolve três segundos."
        ],
        .custom: [
            .english: "The signature court. Every special in the game appears here, plus Gold Rush — five gold coins scattered at once with double points for eight seconds.",
            .chinese: "签名场地。游戏中所有特殊目标都会出现在这里，另外还有「淘金热」——一次撒出五枚金币，八秒内所有得分翻倍。",
            .japanese: "シグネチャーコート。ゲーム内のすべての特殊ゴールが登場し、さらにゴールドラッシュ（金貨5枚が同時に散らばり、8秒間得点2倍）が加わります。",
            .spanish: "La pista insignia. Aquí aparecen todos los especiales del juego, más la Fiebre del oro: cinco monedas de golpe y puntos dobles durante ocho segundos.",
            .portuguese: "A quadra exclusiva. Todos os especiais do jogo aparecem aqui, mais a Febre do ouro: cinco moedas de uma vez e pontos em dobro por oito segundos."
        ]
    ]

    // MARK: - Goal names

    private static let goalNames: [String: [Language: String]] = [
        "normal": [
            .english: "Target", .chinese: "普通目标", .japanese: "ターゲット",
            .spanish: "Objetivo", .portuguese: "Alvo"
        ],
        "small": [
            .english: "Small Goal", .chinese: "小目标", .japanese: "スモールゴール",
            .spanish: "Objetivo pequeño", .portuguese: "Alvo pequeno"
        ],
        "big": [
            .english: "Big Goal", .chinese: "大目标", .japanese: "ビッグゴール",
            .spanish: "Objetivo grande", .portuguese: "Alvo grande"
        ],
        "speed": [
            .english: "Speed Goal", .chinese: "加速目标", .japanese: "スピードゴール",
            .spanish: "Objetivo veloz", .portuguese: "Alvo veloz"
        ],
        "bonus": [
            .english: "Bonus Goal", .chinese: "奖励目标", .japanese: "ボーナスゴール",
            .spanish: "Objetivo extra", .portuguese: "Alvo bônus"
        ],
        "multi": [
            .english: "Multi Goal", .chinese: "多重目标", .japanese: "マルチゴール",
            .spanish: "Objetivo múltiple", .portuguese: "Alvo múltiplo"
        ],
        "time": [
            .english: "Time Goal", .chinese: "加时目标", .japanese: "タイムゴール",
            .spanish: "Objetivo de tiempo", .portuguese: "Alvo de tempo"
        ],
        "gold": [
            .english: "Gold Rush", .chinese: "淘金热", .japanese: "ゴールドラッシュ",
            .spanish: "Fiebre del oro", .portuguese: "Febre do ouro"
        ],
        "token": [
            .english: "Gold Coin", .chinese: "金币", .japanese: "ゴールドコイン",
            .spanish: "Moneda de oro", .portuguese: "Moeda de ouro"
        ]
    ]

    // MARK: - Goal descriptions

    private static let goalDetails: [String: [Language: String]] = [
        "normal": [
            .english: "Worth 1 point.", .chinese: "得 1 分。", .japanese: "1ポイント。",
            .spanish: "Vale 1 punto.", .portuguese: "Vale 1 ponto."
        ],
        "small": [
            .english: "Hard to hit. Worth 3 points.",
            .chinese: "很难命中，得 3 分。",
            .japanese: "小さくて難しい。3ポイント。",
            .spanish: "Difícil de acertar. Vale 3 puntos.",
            .portuguese: "Difícil de acertar. Vale 3 pontos."
        ],
        "big": [
            .english: "Wide and easy. Worth 1 point.",
            .chinese: "又大又好进，得 1 分。",
            .japanese: "大きくて簡単。1ポイント。",
            .spanish: "Ancho y fácil. Vale 1 punto.",
            .portuguese: "Largo e fácil. Vale 1 ponto."
        ],
        "speed": [
            .english: "5 seconds of much faster rolling.",
            .chinese: "5 秒内滚动速度大幅提升。",
            .japanese: "5秒間、ボールがずっと速くなる。",
            .spanish: "5 segundos rodando mucho más rápido.",
            .portuguese: "5 segundos rolando muito mais rápido."
        ],
        "bonus": [
            .english: "Worth 3 points.", .chinese: "得 3 分。", .japanese: "3ポイント。",
            .spanish: "Vale 3 puntos.", .portuguese: "Vale 3 pontos."
        ],
        "multi": [
            .english: "Three targets appear at once.",
            .chinese: "同时出现三个目标。",
            .japanese: "ターゲットが3つ同時に出現。",
            .spanish: "Aparecen tres objetivos a la vez.",
            .portuguese: "Três alvos aparecem de uma vez."
        ],
        "time": [
            .english: "Adds 3 seconds to the clock. Rare.",
            .chinese: "增加 3 秒时间，很少出现。",
            .japanese: "残り時間が3秒増える。レア。",
            .spanish: "Añade 3 segundos. Poco frecuente.",
            .portuguese: "Adiciona 3 segundos. Raro."
        ],
        "gold": [
            .english: "Scatters 5 gold coins and doubles every point for 8 seconds.",
            .chinese: "撒出 5 枚金币，并在 8 秒内所有得分翻倍。",
            .japanese: "金貨を5枚まき散らし、8秒間すべてのポイントが2倍。",
            .spanish: "Esparce 5 monedas y duplica los puntos durante 8 segundos.",
            .portuguese: "Espalha 5 moedas e dobra os pontos por 8 segundos."
        ],
        "token": [
            .english: "Worth 2 points each.", .chinese: "每枚得 2 分。",
            .japanese: "1枚2ポイント。", .spanish: "Vale 2 puntos cada una.",
            .portuguese: "Vale 2 pontos cada."
        ]
    ]
}
