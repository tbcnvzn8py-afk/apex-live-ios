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
            ("bahrain", "巴林国际赛车场"), ("jeddah", "吉达滨海赛道"), ("imola", "伊莫拉赛道")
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
