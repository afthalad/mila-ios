import Foundation
import SwiftSoup

enum SearchFailure: LocalizedError {
    case invalidResponse, blocked(Int), emptyPage
    var errorDescription: String? {
        switch self {
        case .invalidResponse: "The retailer returned an invalid response."
        case .blocked(let code): "The retailer returned HTTP \(code)."
        case .emptyPage: "The retailer's product markup could not be read."
        }
    }
}

struct RetailerSearch: Sendable {
    let retailer: Retailer

    func search(_ query: String, category: ProductCategory, limit: Int = 1) async throws -> [LaptopOffer] {
        var offers = try await listing(query, category: category)
        // A missing SKU on the listing is common. Detail requests fill specifications
        // for a small, relevant subset without sending a full-catalog crawl.
        offers = offers.compactMap { offer in
            guard let match = Matching.level(query: query, offer: offer) else { return nil }
            var result = offer
            result.match = match
            return result
        }
        let candidates = Array(Matching.ranked(offers, query: query).prefix(6))
        if retailer.platform != nil { return Array(candidates.prefix(limit)) }
        let enriched = await withTaskGroup(of: LaptopOffer.self, returning: [LaptopOffer].self) { group in
            for offer in candidates {
                group.addTask { await enrich(offer) }
            }
            var results: [LaptopOffer] = []
            for await offer in group { results.append(offer) }
            return results
        }
        return Array(Matching.ranked(enriched, query: query).prefix(limit))
    }

    private func listing(_ query: String, category: ProductCategory) async throws -> [LaptopOffer] {
        switch retailer.platform {
        case .shopify: return try await shopifyListing(query, category: category)
        case .wooCommerce: return try await wooCommerceListing(query, category: category)
        case nil: break
        }
        let url = searchURL(query)
        switch retailer {
        case .daraz: return try await darazListing(url, query: query, category: category)
        case .abans: return try await abansListing(url, query: query, category: category)
        default: break
        }
        let html: String
        if retailer.needsBrowser {
            html = try await WebPageLoader.shared.html(at: url, waitingFor: cardSelector)
        } else {
            html = try await HTTPClient.html(at: url)
        }
        return try parseSearch(html, base: url, query: query, category: category)
    }

    private func darazListing(_ url: URL, query: String, category: ProductCategory) async throws -> [LaptopOffer] {
        let data = try await HTTPClient.data(at: url, accept: "application/json")
        guard let response = try? JSONDecoder().decode(DarazResponse.self, from: data) else { throw SearchFailure.emptyPage }
        var seen = Set<String>()
        return (response.mods?.listItems ?? []).compactMap { item in
            guard category.accepts(item.name, query: query), !Self.isSecondHand(item.name),
                  let productURL = URL(string: item.itemUrl, relativeTo: retailer.url)?.absoluteURL,
                  seen.insert(productURL.absoluteString).inserted else { return nil }
            return LaptopOffer(retailer: retailer, title: item.name, productURL: productURL,
                               imageURL: item.image.flatMap(URL.init(string:)),
                               priceLKR: item.price.flatMap(Self.decimal), cashPriceLKR: nil,
                               stock: item.inStock == false ? .outOfStock : .inStock,
                               specs: Matching.specs(item.name), fetchedAt: .now)
        }
    }

    private func abansListing(_ url: URL, query: String, category: ProductCategory) async throws -> [LaptopOffer] {
        let data = try await HTTPClient.data(at: url, accept: "application/json")
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let response = try? decoder.decode(AbansResponse.self, from: data) else { throw SearchFailure.emptyPage }
        return response.results.compactMap { item in
            guard category.accepts(item.productName, query: query), !Self.isSecondHand(item.productName),
                  let productURL = URL(string: item.productUrl, relativeTo: retailer.url)?.absoluteURL else { return nil }
            return LaptopOffer(retailer: retailer, title: item.productName.trimmingCharacters(in: .whitespaces), productURL: productURL,
                               imageURL: item.productImageUrl.flatMap(URL.init(string:)),
                               priceLKR: nil, cashPriceLKR: nil, stock: .unknown,
                               specs: Matching.specs(item.productName), fetchedAt: .now)
        }
    }

    private func shopifyListing(_ query: String, category: ProductCategory) async throws -> [LaptopOffer] {
        var components = URLComponents(url: retailer.url, resolvingAgainstBaseURL: false)!
        components.path = "/search/suggest.json"
        components.queryItems = [
            .init(name: "q", value: query),
            .init(name: "resources[type]", value: "product"),
            .init(name: "resources[limit]", value: "10")
        ]
        let data = try await HTTPClient.data(at: components.url!, accept: "application/json")
        guard let response = try? JSONDecoder().decode(ShopifyResponse.self, from: data) else { throw SearchFailure.emptyPage }
        return response.resources.results.products.compactMap { item in
            guard fits(item.title, query: query, category: category), !Self.isSecondHand(item.title),
                  var productURL = URLComponents(string: item.url) else { return nil }
            productURL.query = nil
            guard let url = productURL.url(relativeTo: retailer.url)?.absoluteURL else { return nil }
            return LaptopOffer(retailer: retailer, title: item.title, productURL: url,
                               imageURL: item.image.flatMap(URL.init(string:)),
                               priceLKR: item.price.flatMap(Self.decimal), cashPriceLKR: nil,
                               stock: item.available == false ? .outOfStock : .inStock,
                               specs: Matching.specs(item.title), fetchedAt: .now)
        }
    }

    private func wooCommerceProducts(matching search: String) async throws -> [WooCommerceProduct] {
        var components = URLComponents(url: retailer.url, resolvingAgainstBaseURL: false)!
        components.path = "/wp-json/wc/store/v1/products"
        components.queryItems = [.init(name: "search", value: search), .init(name: "per_page", value: "20")]
        let data = try await HTTPClient.data(at: components.url!, accept: "application/json")
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let products = try? decoder.decode([WooCommerceProduct].self, from: data) else { throw SearchFailure.emptyPage }
        return products
    }

    private func wooCommerceListing(_ query: String, category: ProductCategory) async throws -> [LaptopOffer] {
        var products = try await wooCommerceProducts(matching: query)
        let words = query.split(separator: " ").map(String.init)
        if products.isEmpty, words.count > 1, let longest = words.max(by: { $0.count < $1.count }) {
            products = try await wooCommerceProducts(matching: longest)
        }
        return products.compactMap { item in
            let title = (try? Entities.unescape(item.name)) ?? item.name
            guard fits(title, query: query, category: category), !Self.isSecondHand(title),
                  let url = URL(string: item.permalink) else { return nil }
            return LaptopOffer(retailer: retailer, title: title, productURL: url,
                               imageURL: item.images.first.flatMap { URL(string: $0.src) },
                               priceLKR: item.prices.amount, cashPriceLKR: nil,
                               stock: item.isInStock == false ? .outOfStock : .inStock,
                               specs: Matching.specs(title), fetchedAt: .now)
        }
    }

    private func fits(_ title: String, query: String, category: ProductCategory) -> Bool {
        retailer.isFocused ? !category.isAccessory(title, query: query) : category.accepts(title, query: query)
    }

    private func searchURL(_ query: String) -> URL {
        var components = URLComponents(url: retailer.url, resolvingAgainstBaseURL: false)!
        switch retailer {
        case .laptopLK:
            components.path = "/search"
            components.queryItems = [.init(name: "q", value: query), .init(name: "type", value: "product")]
        case .nanotek, .odel, .cameraLK:
            components.path = "/search"
            components.queryItems = [.init(name: "q", value: query)]
        case .gameStreet:
            components.path = "/search.php"
            components.queryItems = [.init(name: "searchText", value: query)]
        case .chama:
            components.path = "/search"
            components.queryItems = [.init(name: "query", value: query)]
        case .incotech:
            components.path = "/shop"
            components.queryItems = [.init(name: "search", value: query)]
        case .simplyTek, .appleAsia:
            components.path = "/search"
            components.queryItems = [.init(name: "q", value: query), .init(name: "type", value: "product")]
        case .smartMobile:
            components.path = "/index.php"
            components.queryItems = [.init(name: "route", value: "product/search"), .init(name: "search", value: query)]
        case .kapruka:
            components.path = "/srilanka_online_search.jsp"
            components.queryItems = [.init(name: "d", value: query)]
        case .daraz:
            components.path = "/catalog/"
            components.queryItems = [.init(name: "ajax", value: "true"), .init(name: "q", value: query)]
        case .abans:
            components.path = "/search"
            components.queryItems = [.init(name: "query", value: query)]
        case .singer, .singhagiri:
            components.path = "/filter"
            components.queryItems = [.init(name: "search", value: query)]
        case .softlogic:
            components.path = "/search"
            components.queryItems = [.init(name: "search-text", value: query)]
        default:
            components.path = "/"
            components.queryItems = [.init(name: "s", value: query), .init(name: "post_type", value: "product")]
        }
        return components.url!
    }

    private func parseSearch(_ html: String, base: URL, query: String, category: ProductCategory) throws -> [LaptopOffer] {
        let document = try SwiftSoup.parse(html)
        let cards = try document.select(cardSelector).array()
        if cards.isEmpty {
            let text = (try? document.body()?.text())?.lowercased() ?? ""
            let emptyMessages = ["no products", "couldn't find any products", "0 results", "no product that matches", "no results found", "no results for", "not able to find any products"]
            if emptyMessages.contains(where: text.contains) {
                return []
            }
            throw SearchFailure.emptyPage
        }
        var seen = Set<String>()
        return cards.compactMap { card in
            let root = retailer == .chama ? (card.parent()?.parent()?.parent() ?? card) : card
            let heading = titleSelector.flatMap { try? root.select($0).first() }
            let headingLink = heading?.tagName() == "a" ? heading : (try? heading?.select("a[href]").first()) ?? nil
            guard let link = headingLink ?? (try? root.select(linkSelector).first()) ?? nil,
                  let title = heading.flatMap(Self.title(of:)) ?? Self.title(of: link),
                  fits(title, query: query, category: category), !Self.isSecondHand(title),
                  let url = URL(string: (try? link.attr("href")) ?? "", relativeTo: base)?.absoluteURL,
                  Self.sameStore(url, retailer.host),
                  seen.insert(url.absoluteString).inserted else { return nil }
            let contents = (try? root.text()) ?? ""
            let priceElement = priceSelector.flatMap { try? root.select($0).first() }
            let price = priceElement.flatMap(Self.price(in:)) ?? Self.price(contents)
            return LaptopOffer(retailer: retailer, title: title, productURL: url,
                               imageURL: Self.image(in: root, base: base),
                               priceLKR: price, cashPriceLKR: nil,
                               stock: stock(of: root, contents: contents), specs: Matching.specs(title), fetchedAt: .now)
        }
    }

    var cardSelector: String {
        switch retailer {
        case .laptopLK: "[id^=ProductCard_]"
        case .nanotek: "li.ty-catPage-productListItem"
        case .gameStreet: "div.col-sm-3.mb-15:has(.product_title)"
        case .chama: "h3:has(a[href*='/products/'])"
        case .incotech: ".card-product"
        case .kapruka: ".catalogueV2Repeater"
        case .singer: ".productfilter"
        case .singhagiri: "div.product:has(.product_title)"
        case .softlogic: ".product_item"
        case .odel: "div.item[data-product-id]"
        case .cameraLK: ".product-block"
        default: "li.product, div.product.type-product, .product-grid-item, .product-wrapper, .product-card, .card-wrapper, .product-thumb"
        }
    }

    private var linkSelector: String {
        switch retailer {
        case .laptopLK: "a.title-link[href*='/products/']"
        case .nanotek: "a[href*='/product/']"
        case .gameStreet: ".product_title a[href*='product_view.php']"
        case .chama: "h3 a[href*='/products/']"
        case .incotech: "a[href*='/product/']:not(.product-img)"
        case .kapruka: "a[href*='/buyonline/']"
        case .singer, .singhagiri: "a[href*='/product/']"
        case .softlogic: "a[href*='/p/']"
        case .odel: "a.card-link"
        case .cameraLK: "h2 a[href*='/product/']"
        default: "h2 a[href], h3 a[href], .woocommerce-loop-product__link, a[href*='/product/'], a[href*='/products/']"
        }
    }

    private var titleSelector: String? {
        switch retailer {
        case .kapruka: ".catalogueV2heading"
        case .singer: "img[title]"
        case .singhagiri: ".product_title"
        case .softlogic: ".product_name a"
        case .odel: ".name"
        case .cameraLK: "h2 a"
        case _ where Retailer.computerStores.contains(retailer): nil
        default: ".woocommerce-loop-product__title, .wd-entities-title, .product-title, .product-card__title, .product-name, .product_title, .card__heading, .caption h4, h2, h3"
        }
    }

    private var priceSelector: String? {
        switch retailer {
        case .laptopLK: ".product-card__price, .price"
        case .nanotek: ".ty-productBlock-price"
        case .gameStreet: ".redPrice"
        case .chama: "[class*=price]"
        case .incotech: ".price, .card-product-info"
        case .kapruka: ".CatalogueV2price"
        case .singer: ".product__price .price"
        case .singhagiri: ".product_price .price"
        case .softlogic: ".product_price.main"
        case .odel: "span.price"
        case .cameraLK: ".product-price__price"
        default: ".price, .money, .price-item, .price-new"
        }
    }

    // Marketplace sellers list used phones beside new ones, which would win on price alone.
    static func isSecondHand(_ title: String) -> Bool {
        let lower = title.lowercased()
        return ["used", "pre owned", "pre-owned", "preowned", "second hand", "refurbish"].contains { lower.contains($0) }
    }

    private func stock(of root: Element, contents: String) -> Stock {
        if retailer == .laptopLK, let labels = try? root.select("a[x-labels-data]").first()?.attr("x-labels-data") {
            if labels.contains("\"available\": true") { return .inStock }
            if labels.contains("\"available\": false") { return .outOfStock }
        }
        if let classes = try? root.className() {
            if classes.contains("outofstock") { return .outOfStock }
            if classes.contains("instock") { return .inStock }
        }
        return Self.stock(contents)
    }

    private static func title(of link: Element) -> String? {
        let text = ((try? link.text()) ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let attribute = ((try? link.attr("title")) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        // The attribute holds the product name on its own; link text can carry price and rating.
        let title = attribute.isEmpty ? text : attribute
        return title.isEmpty ? nil : title
    }

    private static func sameStore(_ url: URL, _ host: String) -> Bool {
        guard let urlHost = url.host?.lowercased() else { return false }
        return urlHost.replacingOccurrences(of: "www.", with: "") == host.lowercased().replacingOccurrences(of: "www.", with: "")
    }

    // The search page already declares the shop's own icon, so no extra request is needed.
    private static func image(in root: Element, base: URL) -> URL? {
        guard let image = try? root.select("img").first() else { return nil }
        let candidates = ["data-src", "data-lazy-src", "data-original", "data-srcset", "srcset", "src"]
        for attribute in candidates {
            guard let value = try? image.attr(attribute), !value.isEmpty, !value.hasPrefix("data:") else { continue }
            let path = attribute.hasSuffix("srcset") ? value.split(separator: ",").first?.split(separator: " ").first.map(String.init) ?? "" : value
            if let url = URL(string: path.trimmingCharacters(in: .whitespaces), relativeTo: base)?.absoluteURL { return url }
        }
        return nil
    }

    private func enrich(_ offer: LaptopOffer) async -> LaptopOffer {
        guard let html = try? await HTTPClient.html(at: offer.productURL),
              let document = try? SwiftSoup.parse(html) else { return offer }
        var result = offer
        let detail = (try? document.select("main, .product-detail, .product-details, .product_view, .product-info-main").first()?.text())
            ?? (try? document.body()?.text()) ?? ""
        let parsed = Matching.specs(detail)
        result.specs.model = result.specs.model ?? parsed.model
        result.specs.cpu = result.specs.cpu ?? parsed.cpu
        result.specs.gpu = result.specs.gpu ?? parsed.gpu
        result.specs.ramGB = result.specs.ramGB ?? parsed.ramGB
        result.specs.storageGB = result.specs.storageGB ?? parsed.storageGB
        result.specs.display = result.specs.display ?? parsed.display
        if retailer == .laptopLK || retailer == .chama || retailer == .incotech {
            if let cash = Matching.first(#"(?i)cash\s*price\s*:?\s*(?:Rs\.?\s*)?[\d,]+(?:\.\d{2})?"#, in: detail) {
                result.cashPriceLKR = Self.price(cash)
            }
        }
        if retailer == .abans, let sellingPrice = Matching.first(#"selling-price-de">\s*Rs\.?\s*[\d,]+"#, in: html) {
            result.priceLKR = Self.price(sellingPrice) ?? result.priceLKR
        }
        let stockArea = (try? document.select(".product-info, .product-detail, .product-details, .product-main, .product_view").first()?.text()) ?? ""
        if !stockArea.isEmpty, retailer != .laptopLK { result.stock = Self.stock(stockArea) }
        return result
    }

    static func price(in element: Element) -> Decimal? {
        let sale = (try? element.select("ins").first()?.text()) ?? nil
        let text = sale ?? (try? element.text()) ?? ""
        if let value = price(text) { return value }
        guard let digits = Matching.first(#"\d{1,3}(?:,\d{3})+(?:\.\d{2})?|\d{3,}(?:\.\d{2})?"#, in: text) else { return nil }
        return decimal(digits)
    }

    static func price(_ text: String) -> Decimal? {
        let text = text.replacingOccurrences(of: #"(?i)or\s+\d+\s*x\s*(?:Rs\.?|LKR|රු)\s*[\d,]+(?:\.\d{1,2})?\s*with"#, with: " ", options: .regularExpression)
        var source = Substring(text)
        if let sale = text.range(of: "sale price", options: .caseInsensitive) { source = text[sale.upperBound...] }
        guard let value = Matching.first(#"(?i)(?:Rs\.?\s*|LKR\.?\s*|රු\.?\s*)[\d,]+(?:\.\d{1,2})?|[\d,]+(?:\.\d{1,2})?\s*(?:LKR|රු)"#, in: String(source)),
              let digits = Matching.first(#"\d[\d,]*(?:\.\d{1,2})?"#, in: value) else { return nil }
        return decimal(digits)
    }

    private static func decimal(_ digits: String) -> Decimal? {
        guard let value = Decimal(string: digits.replacingOccurrences(of: ",", with: ""), locale: Locale(identifier: "en_US_POSIX")),
              value > 0 else { return nil }
        return value
    }

    static func stock(_ text: String) -> Stock {
        let outOfStock = ["out of stock", "sold out", "currently unavailable", "not available"]
        if outOfStock.contains(where: { text.range(of: $0, options: .caseInsensitive) != nil }) { return .outOfStock }
        if text.range(of: "in stock", options: .caseInsensitive) != nil { return .inStock }
        return .unknown
    }
}

enum HTTPClient {
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 25
        configuration.httpMaximumConnectionsPerHost = 4
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }()

    static func html(at url: URL) async throws -> String {
        let data = try await data(at: url, accept: "text/html,application/xhtml+xml")
        return String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    }

    static func data(at url: URL, accept: String) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue(accept, forHTTPHeaderField: "Accept")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw SearchFailure.invalidResponse }
        guard (200...299).contains(response.statusCode) else { throw SearchFailure.blocked(response.statusCode) }
        guard data.count < 8_000_000 else { throw SearchFailure.invalidResponse }
        return data
    }
}

private struct DarazResponse: Decodable {
    struct Mods: Decodable {
        let listItems: [DarazItem]?
    }
    let mods: Mods?
}

private struct AbansResponse: Decodable {
    let results: [AbansItem]
}

private struct AbansItem: Decodable {
    let productName: String
    let productUrl: String
    let productImageUrl: String?
}

private struct ShopifyResponse: Decodable {
    struct Resources: Decodable { let results: Results }
    struct Results: Decodable { let products: [ShopifyProduct] }
    let resources: Resources
}

private struct ShopifyProduct: Decodable {
    let title: String
    let url: String
    let price: String?
    let image: String?
    let available: Bool?
}

private struct WooCommerceProduct: Decodable {
    struct Prices: Decodable {
        struct Range: Decodable { let minAmount: String? }
        let price: String
        let priceRange: Range?
        let currencyMinorUnit: Int
        var amount: Decimal? {
            let lowest = Decimal(string: price).flatMap { $0 > 0 ? $0 : nil }
                ?? priceRange?.minAmount.flatMap { Decimal(string: $0) }
            guard let value = lowest, value > 0 else { return nil }
            var divisor = Decimal(1)
            for _ in 0..<currencyMinorUnit { divisor *= 10 }
            return value / divisor
        }
    }
    struct Image: Decodable { let src: String }
    let name: String
    let permalink: String
    let prices: Prices
    let images: [Image]
    let isInStock: Bool?
}

private struct DarazItem: Decodable {
    let name: String
    let price: String?
    let itemUrl: String
    let image: String?
    let inStock: Bool?
}
