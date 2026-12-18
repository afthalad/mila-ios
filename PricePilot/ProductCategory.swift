import Foundation

enum ProductCategory: String, CaseIterable, Identifiable, Sendable {
    case laptops = "Laptops", phones = "Phones", tablets = "Tablets", monitors = "Monitors"
    case desktops = "Desktops", components = "Components", gaming = "Gaming", cameras = "Cameras"
    case audio = "Audio", televisions = "TVs", smartwatches = "Smartwatches", wearables = "Wearables"
    case appliances = "Appliances", kitchen = "Kitchen", home = "Home", furniture = "Furniture"
    case beauty = "Beauty", fashion = "Fashion", shoes = "Shoes", sports = "Sports"
    case bicycles = "Bicycles", auto = "Auto", books = "Books", toys = "Toys"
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
        case .auto: electronics + marketplaces
        case .books: [.vijithaYapa, .kapruka, .daraz]
        case .toys: [.toyshop, .kapruka, .daraz, .wish]
        case .all: Retailer.allCases
        }
        var seen = Set<Retailer>()
        return list.filter { seen.insert($0).inserted }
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
        case .auto: ["car", "auto", "vehicle", "headlight", "tyre"]
        case .books: ["book", "novel", "textbook"]
        case .toys: ["toy", "lego", "doll", "puzzle"]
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
