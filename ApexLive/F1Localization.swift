import Foundation

enum F1Localization {
    static func driver(_ acronym: String?) -> String? {
        guard let acronym else { return nil }
        let names = [
            "NOR": "兰多·诺里斯", "VER": "马克斯·维斯塔潘", "PIA": "奥斯卡·皮亚斯特里",
            "LEC": "夏尔·勒克莱尔", "HAM": "刘易斯·汉密尔顿", "RUS": "乔治·拉塞尔",
            "ANT": "基米·安东内利", "HAD": "伊萨克·哈贾尔", "LAW": "利亚姆·劳森",
            "LIN": "阿维德·林德布拉德", "TSU": "角田裕毅", "ALO": "费尔南多·阿隆索",
            "STR": "兰斯·斯特罗尔", "GAS": "皮埃尔·加斯利", "COL": "佛朗哥·克拉平托",
            "ALB": "亚历山大·阿尔本", "SAI": "卡洛斯·塞恩斯", "OCO": "埃斯特班·奥康",
            "BEA": "奥利弗·贝尔曼", "CAM": "拉斐尔·卡马拉", "HUL": "尼科·霍肯伯格",
            "BOR": "加布里埃尔·博托莱托", "PER": "塞尔吉奥·佩雷兹", "BOT": "瓦尔特里·博塔斯",
            "DOO": "杰克·杜汉"
        ]
        return names[acronym.uppercased()]
    }

    static func team(_ name: String) -> String {
        let key = name.lowercased()
        if key.contains("mclaren") { return "迈凯伦" }
        if key.contains("red bull racing") || key == "red bull" { return "红牛车队" }
        if key.contains("racing bulls") || key.contains("rb f1") { return "红牛二队" }
        if key.contains("ferrari") { return "法拉利" }
        if key.contains("mercedes") { return "梅赛德斯" }
        if key.contains("aston martin") { return "阿斯顿·马丁" }
        if key.contains("alpine") { return "阿尔派" }
        if key.contains("williams") { return "威廉姆斯" }
        if key.contains("haas") { return "哈斯" }
        if key.contains("audi") || key.contains("sauber") { return "奥迪" }
        if key.contains("cadillac") { return "凯迪拉克" }
        return name
    }

    static func circuit(_ name: String) -> String {
        let key = name.lowercased()
        let names: [(String, String)] = [
            ("albert park", "阿尔伯特公园赛道"), ("shanghai", "上海国际赛车场"),
            ("suzuka", "铃鹿赛道"), ("miami", "迈阿密国际赛道"),
            ("gilles villeneuve", "吉尔·维伦纽夫赛道"), ("monaco", "摩纳哥赛道"),
            ("catalunya", "巴塞罗那-加泰罗尼亚赛道"), ("red bull ring", "红牛环赛道"),
            ("silverstone", "银石赛道"), ("spa-francorchamps", "斯帕-弗朗科尔尚赛道"),
            ("hungaroring", "亨格罗宁赛道"), ("zandvoort", "赞德沃特赛道"),
            ("monza", "蒙扎国家赛车场"), ("madring", "马德里赛道"),
            ("baku", "巴库城市赛道"), ("sepang", "雪邦国际赛道"),
            ("marina bay", "滨海湾街道赛道"), ("americas", "美洲赛道"),
            ("rodríguez", "赫尔曼诺斯·罗德里格斯赛道"), ("rodriguez", "赫尔曼诺斯·罗德里格斯赛道"),
            ("josé carlos pace", "英特拉格斯赛道"), ("interlagos", "英特拉格斯赛道"),
            ("las vegas", "拉斯维加斯街道赛道"), ("lusail", "卢赛尔国际赛道"),
            ("losail", "卢赛尔国际赛道"), ("yas marina", "亚斯码头赛道"),
            ("bahrain", "巴林国际赛车场"), ("sakhir", "巴林国际赛车场"),
            ("jeddah", "吉达滨海赛道"), ("imola", "伊莫拉赛道")
        ]
        return names.first(where: { key.contains($0.0) })?.1 ?? name
    }

    static func grandPrix(_ name: String) -> String {
        let names = [
            "Australian Grand Prix": "澳大利亚大奖赛", "Chinese Grand Prix": "中国大奖赛",
            "Japanese Grand Prix": "日本大奖赛", "Bahrain Grand Prix": "巴林大奖赛",
            "Saudi Arabian Grand Prix": "沙特阿拉伯大奖赛", "Miami Grand Prix": "迈阿密大奖赛",
            "Emilia Romagna Grand Prix": "艾米利亚-罗马涅大奖赛", "Monaco Grand Prix": "摩纳哥大奖赛",
            "Canadian Grand Prix": "加拿大大奖赛", "Spanish Grand Prix": "西班牙大奖赛",
            "Austrian Grand Prix": "奥地利大奖赛", "British Grand Prix": "英国大奖赛",
            "Belgian Grand Prix": "比利时大奖赛", "Hungarian Grand Prix": "匈牙利大奖赛",
            "Dutch Grand Prix": "荷兰大奖赛", "Italian Grand Prix": "意大利大奖赛",
            "Madrid Grand Prix": "马德里大奖赛", "Azerbaijan Grand Prix": "阿塞拜疆大奖赛",
            "Malaysian Grand Prix": "马来西亚大奖赛", "Singapore Grand Prix": "新加坡大奖赛",
            "United States Grand Prix": "美国大奖赛", "Mexico City Grand Prix": "墨西哥城大奖赛",
            "São Paulo Grand Prix": "圣保罗大奖赛", "Las Vegas Grand Prix": "拉斯维加斯大奖赛",
            "Qatar Grand Prix": "卡塔尔大奖赛", "Abu Dhabi Grand Prix": "阿布扎比大奖赛"
        ]
        return names[name] ?? name.replacingOccurrences(of: "Grand Prix", with: "大奖赛")
    }

    static func resultStatus(_ status: String?) -> String {
        guard let status else { return "—" }
        if status == "Finished" { return "完赛" }
        if status.hasPrefix("+") { return status.replacingOccurrences(of: "Lap", with: "圈") }
        let names = [
            "Retired": "退赛", "Accident": "事故退赛", "Collision": "碰撞退赛",
            "Engine": "引擎故障", "Brakes": "刹车故障", "Transmission": "变速箱故障",
            "Electrical": "电气故障", "Hydraulics": "液压故障", "Suspension": "悬挂故障",
            "Disqualified": "取消资格", "Did not start": "未发车", "Withdrew": "退出比赛",
            "Did not qualify": "未获参赛资格", "Mechanical": "机械故障", "Wheel": "车轮故障"
        ]
        return names[status] ?? status
    }

    static func nationalityFlag(_ nationality: String?) -> String? {
        guard let nationality else { return nil }
        let flags = [
            "Italian": "🇮🇹", "Dutch": "🇳🇱", "British": "🇬🇧", "German": "🇩🇪",
            "Spanish": "🇪🇸", "Monegasque": "🇲🇨", "Mexican": "🇲🇽", "Australian": "🇦🇺",
            "French": "🇫🇷", "Finnish": "🇫🇮", "Japanese": "🇯🇵", "Brazilian": "🇧🇷",
            "Canadian": "🇨🇦", "Austrian": "🇦🇹", "Thai": "🇹🇭", "Danish": "🇩🇰",
            "Chinese": "🇨🇳", "American": "🇺🇸", "Argentine": "🇦🇷", "New Zealander": "🇳🇿"
        ]
        return flags[nationality]
    }

    static func raceControlTranslation(_ message: String) -> String {
        let value = message.uppercased()
        let subject = cars(in: value).first ?? "相关车手"

        if value.contains("DELETED") && value.contains("TRACK LIMITS") {
            let turn = capture(#"TURN\s+(\d+)"#, in: value) ?? "相关"
            if value.contains("NEXT LAP") {
                return "\(subject)下一圈成绩因在第 \(turn) 弯超出赛道限制被取消。"
            }
            if let time = capture(#"TIME\s+([0-9:.]+)"#, in: value) {
                return "\(subject)的圈速 \(time) 因在第 \(turn) 弯超出赛道限制被取消。"
            }
            return "\(subject)的圈速因在第 \(turn) 弯超出赛道限制被取消。"
        }
        if value.contains("BLACK AND WHITE") {
            return value.contains("TRACK LIMITS") ? "\(subject)因超出赛道限制，被出示黑白旗警告。" : "\(subject)被出示黑白旗警告。"
        }
        if let seconds = capture(#"(\d+)\s+SECOND(?:S)?\s+TIME\s+PENALTY"#, in: value) {
            return "\(subject)被处以 \(seconds) 秒罚时。"
        }
        if value.contains("DRIVE THROUGH PENALTY") { return "\(subject)被判通过维修区。" }
        if value.contains("STOP AND GO PENALTY") { return "\(subject)被判停站处罚。" }
        if value.contains("GRID PENALTY") { return "\(subject)被罚退后发车。" }
        if value.contains("DISQUALIFIED") { return "\(subject)被取消比赛资格。" }
        if value.contains("NO FURTHER ACTION") { return "\(subject)不再采取进一步行动。" }
        if value.contains("INCIDENT INVOLVING") {
            let involved = cars(in: value).joined(separator: "、")
            return "涉及 \(involved) 的事故正在接受赛会调查。"
        }
        if value.contains("UNDER INVESTIGATION") || value.contains("INVESTIGATED") {
            return "\(subject)正在接受赛会调查。"
        }
        if value.contains("NOTED") { return "\(subject)已被赛会记录。" }
        if value.contains("PENALTY") || value.contains("PENALISED") { return "\(subject)受到赛会处罚。" }

        if value.contains("DOUBLE YELLOW"), let sector = capture(#"SECTOR\s+(\d+)"#, in: value) {
            return "第 \(sector) 赛段双黄旗。"
        }
        if value.contains("YELLOW FLAG"), let sector = capture(#"SECTOR\s+(\d+)"#, in: value) {
            return "第 \(sector) 赛段黄旗。"
        }
        if value.contains("RED FLAG") { return "红旗，比赛暂停。" }
        if value.contains("GREEN FLAG") { return "绿旗，比赛恢复。" }
        if value.contains("CHEQUERED FLAG") { return "方格旗，比赛结束。" }
        if value.contains("BLUE FLAG") { return "蓝旗，请让行快车。" }
        if value.contains("WHITE FLAG") { return "白旗。" }

        if value.contains("VIRTUAL SAFETY CAR ENDING") { return "虚拟安全车即将结束。" }
        if value.contains("VIRTUAL SAFETY CAR DEPLOYED") { return "虚拟安全车已启用。" }
        if value.contains("SAFETY CAR IN THIS LAP") { return "安全车将在本圈结束后返回维修区。" }
        if value.contains("SAFETY CAR DEPLOYED") { return "安全车已出动。" }
        if value.contains("SAFETY CAR") { return "安全车相关通知。" }
        if value.contains("SESSION STARTED") { return "比赛开始。" }
        if value.contains("SESSION SUSPENDED") { return "比赛暂停。" }
        if value.contains("SESSION RESUMED") || value.contains("RESTART") { return "比赛恢复或重新开始。" }
        if value.contains("FORMATION LAP") { return "暖胎圈开始。" }

        if value.contains("GREEN LIGHT") && value.contains("PIT EXIT OPEN") { return "绿灯亮起，维修区出口已开放。" }
        if value.contains("PIT EXIT OPEN") { return "维修区出口已开放。" }
        if value.contains("PIT EXIT CLOSED") { return "维修区出口已关闭。" }
        if value.contains("PIT ENTRY OPEN") { return "维修区入口已开放。" }
        if value.contains("PIT ENTRY CLOSED") { return "维修区入口已关闭。" }
        if value.contains("PIT LANE OPEN") { return "维修区通道已开放。" }
        if value.contains("PIT LANE CLOSED") { return "维修区通道已关闭。" }
        if value.contains("DRS ENABLED") { return "DRS 已启用。" }
        if value.contains("DRS DISABLED") { return "DRS 已停用。" }
        if value.contains("TRACK CLEAR") { return "赛道已清理完毕。" }
        if value.contains("DEBRIS ON TRACK") { return "赛道上有碎片。" }
        if value.contains("MARSHALS ON TRACK") { return "赛道工作人员正在赛道上作业。" }
        if value.contains("SLIPPERY TRACK") { return "赛道湿滑。" }

        if value.contains("RISK OF RAIN") {
            let session = value.contains("PRACTICE 1") ? "第一次练习赛"
                : value.contains("PRACTICE 2") ? "第二次练习赛"
                : value.contains("PRACTICE 3") ? "第三次练习赛"
                : value.contains("QUALIFYING") ? "排位赛"
                : value.contains("SPRINT") ? "冲刺赛" : "正赛"
            let rain = capture(#"IS\s+(\d+)%"#, in: value) ?? "未知"
            return "\(session)降雨概率为 \(rain)%。"
        }
        if let temperature = capture(#"AIR TEMPERATURE\s+([0-9.]+)"#, in: value) {
            return "空气温度为 \(temperature)°C。"
        }
        if let temperature = capture(#"TRACK TEMPERATURE\s+([0-9.]+)"#, in: value) {
            return "赛道温度为 \(temperature)°C。"
        }
        if let humidity = capture(#"HUMIDITY\s+([0-9.]+)"#, in: value) {
            return "空气湿度为 \(humidity)%。"
        }
        if let wind = capture(#"WIND SPEED\s+([0-9.]+)"#, in: value) {
            return "风速为 \(wind) 米/秒。"
        }
        if value.contains("FASTEST LAP") { return "\(subject)做出最快圈速。" }
        if value.contains("TRACK LIMITS") {
            let turn = capture(#"TURN\s+(\d+)"#, in: value) ?? "相关"
            return "\(subject)在第 \(turn) 弯超出赛道限制。"
        }
        return raceControlSummary(message) + "。"
    }

    private static func capture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: text.utf16.count)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private static func cars(in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: #"(?:CARS?|AND)\s+(\d+)\s+\(([^)]+)\)"#, options: [.caseInsensitive]) else { return [] }
        return regex.matches(in: text, range: NSRange(location: 0, length: text.utf16.count)).compactMap { match in
            guard let number = Range(match.range(at: 1), in: text),
                  let acronym = Range(match.range(at: 2), in: text) else { return nil }
            return "\(text[number]) 号车（\(text[acronym])）"
        }
    }

    static func raceControlSummary(_ message: String) -> String {
        let value = message.uppercased()
        if value.contains("BLACK AND WHITE") { return "黑白旗警告" }
        if value.contains("VIRTUAL SAFETY CAR") { return "虚拟安全车" }
        if value.contains("SAFETY CAR") { return "安全车" }
        if value.contains("RED FLAG") { return "红旗" }
        if value.contains("YELLOW FLAG") || value.contains("DOUBLE YELLOW") { return "黄旗" }
        if value.contains("GREEN FLAG") { return "绿旗，比赛恢复" }
        if value.contains("CHEQUERED") { return "方格旗，比赛结束" }
        if value.contains("TRACK LIMITS") { return "超出赛道限制" }
        if value.contains("INVESTIGATION") || value.contains("INVESTIGATED") { return "赛会调查" }
        if value.contains("PENALTY") || value.contains("PENALISED") { return "赛会处罚" }
        if value.contains("DRS") { return "DRS 通知" }
        if value.contains("PIT LANE") { return "维修区通知" }
        return "赛会通知"
    }
}
