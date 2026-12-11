import Foundation

enum Matching {
    static func tokens(_ string: String) -> [String] {
        string.uppercased().replacingOccurrences(of: "[^A-Z0-9]+", with: " ", options: .regularExpression)
            .split(separator: " ").map(String.init)
    }

    static func model(_ string: String) -> String? {
        // Full suffixes distinguish FA507NU from FA507NVR, for example.
        let pattern = #"\b[A-Z]{1,4}\d{3,5}[A-Z0-9]*(?:-[A-Z0-9]+)?\b"#
        return first(pattern, in: string.uppercased())
    }

    static func specs(_ text: String) -> LaptopSpecs {
        let upper = text.uppercased()
        let cpu = first(#"\b(?:RYZEN(?:\s+AI)?\s*[3579](?:[- ]\d{3,5}[A-Z]*)?|(?:INTEL\s+)?(?:CORE\s+ULTRA|CORE\s+I|CORE)\s*[3579](?:[- ]\d{3,5}[A-Z]*)?|M[1-9](?:\s+(?:PRO|MAX))?)\b"#, in: upper)
        let gpu = first(#"\b(?:RTX|GTX)\s*\d{3,4}(?:\s*TI)?\b"#, in: upper)
        let ram = first(#"\b(\d{1,2})\s*GB\s*(?:DDR\d|RAM|MEMORY)\b"#, in: upper).flatMap { Int(first(#"\d+"#, in: $0) ?? "") }
        let storage = first(#"\b(\d{3,4})\s*GB\s*(?:NVME|SSD|M\.2|STORAGE)\b"#, in: upper)
            .flatMap { Int(first(#"\d+"#, in: $0) ?? "") }
            ?? first(#"\b(\d)\s*TB\s*(?:NVME|SSD|M\.2|STORAGE)\b"#, in: upper)
            .flatMap { Int(first(#"\d+"#, in: $0) ?? "").map { $0 * 1024 } }
        let display = first(#"\b\d{2}(?:\.\d)?\s*(?:INCH|\"|″)"#, in: upper)
        return LaptopSpecs(model: model(upper), cpu: cpu, gpu: gpu, ramGB: ram, storageGB: storage, display: display)
    }

    static func level(query: String, offer: LaptopOffer) -> MatchLevel? {
        let q = tokens(query)
        let titleTokens = tokens(offer.title)
        guard !q.isEmpty else { return nil }
        if let requestedModel = model(query) {
            let candidate = offer.specs.model ?? model(offer.title)
            guard let candidate, candidate.hasPrefix(requestedModel) || requestedModel.hasPrefix(candidate) else { return nil }
            return candidate == requestedModel ? .exactModel : .modelFamily
        }
        let significant = q.filter { !fillerWords.contains($0) && ($0.count > 1 || $0.rangeOfCharacter(from: .decimalDigits) != nil) }
        let terms = searchTerms(titleTokens)
        guard !significant.isEmpty, significant.allSatisfy({ matches($0, in: terms) }) else { return nil }
        return .nameOnly
    }

    static let fillerWords: Set<String> = ["A", "AN", "AND", "THE", "OF", "IN", "ON", "TO", "OR", "BY", "AT", "FOR", "WITH"]

    static let wordAliases: [String: [String]] = [
        "SAMSUNG": ["GALAXY"],
        "APPLE": ["IPHONE", "IPAD", "MACBOOK", "IMAC", "AIRPODS"],
        "GOOGLE": ["PIXEL"],
        "XIAOMI": ["REDMI", "POCO"],
        "TV": ["TELEVISION"]
    ]

    static func searchTerms(_ words: [String]) -> Set<String> {
        let splitWords = words.flatMap { word -> [String] in
            guard let digitStart = word.firstIndex(where: \.isNumber), digitStart != word.startIndex else { return [] }
            let letters = word[..<digitStart], digits = word[digitStart...]
            guard letters.allSatisfy(\.isLetter), digits.allSatisfy(\.isNumber) else { return [] }
            return [String(letters), String(digits)]
        }
        let joinedWords = zip(words, words.dropFirst()).map { $0 + $1 }
        return Set(words + splitWords + joinedWords)
    }

    static func matches(_ word: String, in terms: Set<String>) -> Bool {
        if terms.contains(word) || terms.contains(word + "S") || terms.contains(word + "ES") { return true }
        if word.count > 3, word.hasSuffix("S"), terms.contains(String(word.dropLast())) { return true }
        if wordAliases[word]?.contains(where: terms.contains) == true { return true }
        guard word.count >= 5, word.allSatisfy(\.isLetter) else { return false }
        return terms.contains { term in
            abs(term.count - word.count) <= 1 && term.allSatisfy(\.isLetter)
                && Array(word).difference(from: Array(term)).count <= 2
        }
    }

    static func relevance(query: String, offer: LaptopOffer) -> Int {
        let title = Set(tokens(offer.title))
        let terms = searchTerms(tokens(offer.title))
        let queryTokens = tokens(query)
        let matchedWords = queryTokens.filter { title.contains($0) }.count * 2
            + queryTokens.filter { matches($0, in: terms) }.count
        let requestedModel = model(query)
        let candidateModel = offer.specs.model ?? model(offer.title)
        let modelScore: Int
        switch offer.match {
        case .exactModel: modelScore = 2_000
        case .modelFamily: modelScore = 1_000
        case .nameOnly: modelScore = 0
        }
        // Keep the full SKU decisive, then prefer the listing with the most
        // words from the user's request (brand, series and configuration).
        let modelSpecificity = requestedModel != nil && candidateModel == requestedModel ? 100 : 0
        return modelScore + modelSpecificity + matchedWords * 10
    }

    static func ranked(_ offers: [LaptopOffer], query: String) -> [LaptopOffer] {
        offers.map { (offer: $0, score: relevance(query: query, offer: $0)) }
            .sorted { a, b in
                if a.score != b.score { return a.score > b.score }
                switch (a.offer.displayPrice, b.offer.displayPrice) {
                case let (aPrice?, bPrice?) where aPrice != bPrice: return aPrice < bPrice
                case (.some, .none): return true
                case (.none, .some): return false
                default: return a.offer.productURL.absoluteString < b.offer.productURL.absoluteString
                }
            }
            .map(\.offer)
    }

    static func equivalent(_ a: LaptopOffer, _ b: LaptopOffer) -> Bool {
        guard let am = a.specs.model, let bm = b.specs.model, am == bm else { return false }
        // Unknown dimensions cannot establish an exact configuration match.
        guard let ac = a.specs.cpu, let bc = b.specs.cpu, ac == bc,
              let ag = a.specs.gpu, let bg = b.specs.gpu, ag == bg,
              let ar = a.specs.ramGB, let br = b.specs.ramGB, ar == br,
              let asg = a.specs.storageGB, let bsg = b.specs.storageGB, asg == bsg else { return false }
        return true
    }

    static func first(_ pattern: String, in text: String) -> String? {
        guard let range = text.range(of: pattern, options: .regularExpression) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
