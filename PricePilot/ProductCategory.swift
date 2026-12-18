import Foundation

enum ProductCategory: String, CaseIterable, Identifiable, Sendable {
    case laptops = "Laptops", phones = "Phones", tablets = "Tablets", monitors = "Monitors"
    case desktops = "Desktops", components = "Components", gaming = "Gaming", cameras = "Cameras"
    case audio = "Audio", televisions = "TVs", smartwatches = "Smartwatches", wearables = "Wearables"
    case appliances = "Appliances", kitchen = "Kitchen", home = "Home", furniture = "Furniture"
    case beauty = "Beauty", fashion = "Fashion", shoes = "Shoes", sports = "Sports"
    case bicycles = "Bicycles", automobile = "Automobile", books = "Books", toys = "Toys"
    case pets = "Pets", baby = "Baby", tools = "Tools"
    case all = "All stores"
    var id: String { rawValue }
    var index: Int { Self.allCases.firstIndex(of: self)! }
    static let browsable = allCases.filter { $0 != .all }

    // The stores that sell this category. Searching only these is much faster than asking every store.
    var stores: [Retailer] {
        let computers = Retailer.computerStores + [.myTechPoint, .clickMart]
        let appleShops: [Retailer] = [.idealz, .appleAsia, .appleMe, .simplyTek]
        let electronics: [Retailer] = [.abans, .singer, .softlogic, .singhagiri]
        let marketplaces: [Retailer] = [.daraz, .kapruka, .wasi, .wish]
        let list: [Retailer] = switch self {
        case .laptops, .desktops: computers + appleShops + electronics + marketplaces
        case .monitors, .components: computers + marketplaces
        case .phones, .tablets, .smartwatches, .wearables: Retailer.phoneStores + electronics + marketplaces + [.clickMart]
        case .gaming: computers + [.gameInk] + electronics + marketplaces
        case .cameras: Retailer.cameraStores + electronics + marketplaces
        case .audio: Retailer.phoneStores + computers + electronics + marketplaces
        case .televisions, .appliances, .kitchen, .home, .furniture: electronics + marketplaces + [.clickMart]
        case .beauty: Retailer.beautyStores + [.odel, .daraz, .kapruka]
        case .fashion: Retailer.fashionStores + [.daraz, .kapruka]
        case .shoes: Retailer.shoeStores + [.odel, .daraz]
        case .sports: Retailer.sportsStores + [.daraz, .kapruka]
        case .bicycles: Retailer.sportsStores + [.singer, .abans, .daraz, .kapruka]
        case .automobile: [.greasemonkey, .maxbo, .elecshop] + electronics + marketplaces
        case .books: [.vijithaYapa, .kapruka, .daraz]
        case .toys: [.toyshop, .kapruka, .daraz, .wish]
        case .pets: Retailer.petStores + [.kapruka, .daraz]
        case .baby: Retailer.babyStores + [.kapruka, .daraz, .wish]
        case .tools: [.maxbo, .elecshop] + marketplaces
        case .all: Retailer.allCases
        }
        var seen = Set<Retailer>()
        return list.filter { seen.insert($0).inserted }
    }

    // Popular products shown when a category is selected. Tapping one searches it.
    var popularProducts: [String] {
        switch self {
        case .laptops: ["macbook air m4", "macbook air m3", "macbook pro m4", "hp victus 15", "asus vivobook 15", "lenovo ideapad slim 3", "dell inspiron 15", "asus tuf gaming a15", "lenovo loq", "acer aspire 7"]
        case .phones: ["iphone 17", "iphone 16", "iphone 15", "samsung galaxy s25 ultra", "samsung galaxy s25", "samsung galaxy a56", "samsung galaxy a36", "samsung galaxy a16", "redmi note 14", "google pixel 9"]
        case .tablets: ["ipad air m3", "ipad 11th generation", "ipad mini", "samsung galaxy tab s10", "samsung galaxy tab a9", "redmi pad pro", "xiaomi pad 7", "lenovo tab m11"]
        case .monitors: ["samsung odyssey g5", "lg ultragear", "dell s2421h", "aoc 24g2", "asus tuf vg249q", "msi g2412", "xiaomi a27i"]
        case .desktops: ["mac mini m4", "imac m4", "mac studio", "hp all in one", "dell optiplex", "lenovo ideacentre"]
        case .components: ["rtx 4060", "rtx 5060", "rtx 4070 super", "ryzen 5 7600", "ryzen 7 7800x3d", "intel core i5 14400f", "samsung 990 pro", "kingston fury ddr5", "corsair vengeance ddr4", "wd blue sn580"]
        case .gaming: ["ps5 slim", "ps5 pro", "dualsense controller", "nintendo switch 2", "nintendo switch oled", "xbox series x", "xbox series s", "meta quest 3"]
        case .cameras: ["canon eos r50", "sony zv-e10", "sony a6400", "nikon z50", "fujifilm x-s20", "gopro hero 13", "dji osmo pocket 3", "insta360 x4"]
        case .audio: ["airpods pro 2", "airpods 4", "sony wh-1000xm5", "jbl flip 6", "jbl charge 5", "samsung galaxy buds 3", "soundcore life q30", "jbl tune 520bt", "marshall emberton"]
        case .televisions: ["samsung 55 crystal uhd", "lg 55 uhd", "sony bravia 65", "tcl 43 smart tv", "hisense 50 uhd", "samsung 43 smart tv"]
        case .smartwatches: ["apple watch series 10", "apple watch se", "samsung galaxy watch 7", "samsung galaxy watch ultra", "amazfit gtr 4", "huawei watch gt 5", "redmi watch 5", "garmin forerunner 265"]
        case .wearables: ["xiaomi smart band 9", "mi band 8", "fitbit charge 6", "huawei band 9", "samsung galaxy fit 3", "amazfit band 7"]
        case .appliances: ["lg inverter refrigerator", "samsung front load washing machine", "singer washing machine", "hitachi refrigerator", "panasonic inverter ac", "lg dual inverter ac", "dyson vacuum cleaner"]
        case .kitchen: ["philips air fryer", "ninja air fryer", "nutribullet blender", "philips blender", "kenwood stand mixer", "panasonic rice cooker", "prestige pressure cooker", "nescafe dolce gusto"]
        case .home: ["kdk ceiling fan", "singer table fan", "philips steam iron", "philips led bulb", "xiaomi robot vacuum", "xiaomi air purifier", "panasonic iron"]
        case .furniture: ["office chair", "gaming chair", "study table", "computer desk", "bookshelf", "sofa bed", "wardrobe"]
        case .beauty: ["dior sauvage", "lattafa asad", "armaf club de nuit", "versace eros", "chanel coco mademoiselle", "cerave moisturizing cream", "the ordinary niacinamide", "nivea soft"]
        case .fashion: ["oversized t shirt", "linen shirt", "denim jeans", "hoodie", "cargo pants", "maxi dress", "polo t shirt"]
        case .shoes: ["nike air force 1", "adidas samba", "nike air max 90", "skechers go walk", "adidas ultraboost", "puma suede", "crocs classic clog", "new balance 550"]
        case .sports: ["kookaburra cricket bat", "yonex badminton racket", "adidas football", "nivia football", "dumbbell set", "yoga mat", "spalding basketball", "skipping rope"]
        case .bicycles: ["mountain bike", "kids bicycle", "road bike", "bmx bicycle", "folding bicycle", "electric bicycle"]
        case .automobile: ["engine oil", "car battery", "70mai dash cam", "tyre inflator", "jump starter", "car shampoo", "car vacuum cleaner", "motorbike helmet", "car phone holder", "wiper blade"]
        case .books: ["harry potter", "atomic habits", "rich dad poor dad", "the alchemist", "ikigai", "psychology of money", "sapiens"]
        case .toys: ["lego classic", "lego technic", "hot wheels", "barbie doll", "rubiks cube", "rc car", "uno cards", "monopoly"]
        case .pets: ["royal canin", "pedigree dog food", "whiskas cat food", "drools", "cat litter", "dog shampoo", "dog leash", "cat toy"]
        case .baby: ["baby stroller", "baby diapers", "baby car seat", "feeding bottle", "baby walker", "baby carrier", "baby wipes", "high chair"]
        case .tools: ["cordless drill", "angle grinder", "impact drill", "tool kit", "jigsaw", "pressure washer", "multimeter", "screwdriver set"]
        case .all: []
        }
    }

    // The retailer sites are general catalogs. These hints prevent a broad search
    // from comparing a monitor with a computer, or an accessory with a phone.
    var titleHints: [String] {
        switch self {
        case .laptops: ["laptop", "notebook", "macbook", "thinkpad", "ideapad", "vivobook", "tuf gaming", "rog zephyrus"]
        case .phones: ["phone", "iphone", "galaxy", "pixel", "redmi", "oneplus", "samsung", "fold", "flip", "xiaomi", "poco", "huawei", "honor", "oppo", "vivo", "realme", "nokia", "motorola", "infinix", "tecno"]
        case .tablets: ["tablet", "ipad", "galaxy tab"]
        case .monitors: ["monitor", "display"]
        case .desktops: ["desktop", "pc", "mac mini", "imac", "workstation"]
        case .components: ["graphics card", "gpu", "processor", "motherboard", "memory", "ram", "ssd", "power supply"]
        case .gaming: ["console", "controller", "playstation", "xbox", "nintendo", "game", "ps5", "ps4", "switch", "gaming", "dualsense"]
        case .cameras: ["camera", "lens", "dslr", "mirrorless"]
        case .audio: ["headphone", "earbud", "earphone", "headset", "speaker", "microphone", "soundbar", "airpods", "buds", "audio", "partybox"]
        case .televisions: ["tv", "television", "oled", "qled"]
        case .smartwatches: ["smartwatch", "smart watch", "apple watch", "galaxy watch"]
        case .wearables: ["fitness", "tracker", "band", "wearable"]
        case .appliances: ["washer", "washing machine", "dryer", "refrigerator", "fridge", "vacuum"]
        case .kitchen: ["coffee", "blender", "oven", "kettle", "microwave", "toaster", "air fryer"]
        case .home: ["home", "sofa", "lamp", "decor", "rug", "fan", "iron", "light", "curtain", "pillow", "mattress", "bedsheet", "storage", "vacuum", "mop", "clock", "mirror"]
        case .furniture: ["chair", "table", "desk", "sofa", "bed", "shelf"]
        case .beauty: ["perfume", "skincare", "makeup", "beauty", "cosmetic"]
        case .fashion: ["shirt", "dress", "jacket", "clothing", "jeans", "bag", "backpack"]
        case .shoes: ["shoe", "sneaker", "boot", "trainer"]
        case .sports: ["sport", "basketball", "football", "cricket", "fitness"]
        case .bicycles: ["bicycle", "bike", "cycle"]
        case .automobile: ["car", "auto", "vehicle", "motor", "bike", "headlight", "tyre", "tire", "battery", "engine", "oil", "wiper", "helmet", "dash cam", "inflator", "jump starter", "holder"]
        case .books: ["book", "novel", "textbook"]
        case .toys: ["toy", "lego", "doll", "puzzle"]
        case .pets: ["pet", "dog", "cat", "puppy", "kitten", "bird", "fish", "litter", "leash", "collar"]
        case .baby: ["baby", "infant", "toddler", "newborn", "diaper", "stroller", "pram", "feeding", "walker", "nursery"]
        case .tools: ["drill", "grinder", "saw", "tool", "wrench", "spanner", "screwdriver", "hammer", "multimeter", "washer", "blower", "sander", "welding"]
        case .all: []
        }
    }

    // Marketplace listings are mostly add-ons, which would undercut the product on price.
    static let accessoryWords = ["case", "casing", "cover", "protector", "charger", "cable", "holder",
                                 "tempered", "glass", "adapter", "strap", "power bank", "camshield",
                                 "pouch", "lens", "defender", "screen guard", "grip", "lubricant",
                                 "bicycle tube", "inner tube", "spare part", "tyre", "bracket",
                                 "bag", "eyecup", "eyepiece", "backpack", "briefcase", "laptop sleeve",
                                 "tablet sleeve", "sleeve case", "cooling pad", "cooler pad", "cooling fan",
                                 "laptop stand", "tablet stand", "phone stand", "monitor stand", "monitor arm",
                                 "docking station", "usb hub", "mouse pad", "keyboard cover", "laptop keyboard",
                                 "laptop battery", "laptop screen", "laptop table", "laptop desk", "sticker", "decal"]

    private static let accessoryPatterns: [String: NSRegularExpression] = Dictionary(
        uniqueKeysWithValues: accessoryWords.map { word in
            (word, try! NSRegularExpression(pattern: "\\b\(NSRegularExpression.escapedPattern(for: word))(?:e?s)?\\b", options: .caseInsensitive))
        }
    )

    private static func mentions(_ word: String, in text: String) -> Bool {
        accessoryPatterns[word]?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    // A word the category itself sells, such as a camera lens, is a product and not an add-on.
    func isAccessory(_ title: String, query: String) -> Bool {
        let lower = title.lowercased()
        let asked = query.lowercased()
        if !asked.contains("for"),
           lower.range(of: #"(^|[\s(])for[\s-](?!(men|women|him|her|kids|boys|girls|unisex|baby|babies)\b)"#, options: .regularExpression) != nil {
            return true
        }
        return Self.accessoryWords.filter { !titleHints.contains($0) && !asked.contains($0) }.contains { Self.mentions($0, in: lower) }
    }

    func accepts(_ title: String, query: String) -> Bool {
        let lower = title.lowercased()
        if isAccessory(title, query: query) { return false }
        if self == .all { return true }
        if self == .laptops {
            guard !["monitor", "keyboard", "mouse", "charger", "bag", "backpack", "sleeve", "cooling", "cooler", "desktop"].contains(where: lower.contains) else { return false }
        }
        // Full model queries are precise enough even when a merchant omits a type label.
        if Matching.model(query) != nil { return true }
        return titleHints.contains(where: lower.contains)
    }
}
