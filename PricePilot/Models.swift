import Foundation
import SwiftData

enum Retailer: String, CaseIterable, Codable, Identifiable, Sendable {
    case laptopLK, nanotek, gameStreet, chama, incotech

    case lifeMobile, idealz, doctorMobile, geniusMobile, celltronics, appleAsia, smartMobile, simplyTek, appleMe, techmart

    case kapruka, daraz, wasi

    case abans, singer, softlogic, singhagiri

    case odel, moose, coolPlanet, fashionBug, springAndSummer, thilakawardhana, kellyFelder

    case shoesLK, cleats, bata

    case perfuma, theClutch, brandStore

    case hsHoldings, eser, ratnapuraStores, gsSports, cameraLK, vijithaYapa, toyshop, agc

    case clickMart, wish, gameInk, myTechPoint, cameraFactory, shutterHouse

    case greasemonkey, maxbo, elecshop, myPets, petmart, petBay, babyKingdom, babyCare, kidzCare

    static let computerStores: [Retailer] = [.laptopLK, .nanotek, .gameStreet, .chama, .incotech]
    static let phoneStores: [Retailer] = [.lifeMobile, .idealz, .doctorMobile, .geniusMobile, .celltronics, .appleAsia, .smartMobile, .simplyTek, .appleMe, .techmart]
    static let fashionStores: [Retailer] = [.odel, .moose, .coolPlanet, .fashionBug, .springAndSummer, .thilakawardhana, .kellyFelder]
    static let shoeStores: [Retailer] = [.shoesLK, .cleats, .bata]
    static let beautyStores: [Retailer] = [.perfuma, .theClutch, .brandStore]
    static let sportsStores: [Retailer] = [.hsHoldings, .eser, .ratnapuraStores, .gsSports, .cleats]
    static let cameraStores: [Retailer] = [.cameraLK, .cameraFactory, .shutterHouse]
    static let petStores: [Retailer] = [.myPets, .petmart, .petBay]
    static let babyStores: [Retailer] = [.babyKingdom, .babyCare, .kidzCare]
    static let focusedStores = Set(fashionStores + shoeStores + beautyStores + sportsStores + cameraStores + petStores + babyStores
                                   + [.vijithaYapa, .toyshop, .agc, .gameInk, .myTechPoint, .greasemonkey])
    var needsBrowser: Bool { self == .chama || self == .odel }
    var isFocused: Bool { Self.focusedStores.contains(self) }

    var platform: StorePlatform? {
        switch self {
        case .coolPlanet, .fashionBug, .springAndSummer, .thilakawardhana, .kellyFelder, .shoesLK, .cleats, .agc,
             .myPets, .petmart, .petBay, .babyKingdom: .shopify
        case .moose, .bata, .perfuma, .theClutch, .brandStore, .hsHoldings, .eser, .vijithaYapa, .toyshop,
             .wasi, .ratnapuraStores, .gsSports,
             .clickMart, .wish, .gameInk, .myTechPoint, .cameraFactory, .shutterHouse,
             .greasemonkey, .maxbo, .elecshop, .babyCare, .kidzCare: .wooCommerce
        default: nil
        }
    }

    var id: String { rawValue }
    var name: String {
        switch self {
        case .laptopLK: "Laptop.lk"
        case .nanotek: "Nanotek"
        case .gameStreet: "GameStreet"
        case .chama: "Chama Computers"
        case .incotech: "Incotech"
        case .lifeMobile: "Life Mobile"
        case .idealz: "iDealz"
        case .doctorMobile: "Doctor Mobile"
        case .geniusMobile: "Genius Mobile"
        case .celltronics: "Celltronics"
        case .appleAsia: "Apple Asia"
        case .smartMobile: "Smart Mobile"
        case .simplyTek: "SimplyTek"
        case .appleMe: "AppleMe"
        case .techmart: "TechMart"
        case .kapruka: "Kapruka"
        case .daraz: "Daraz"
        case .wasi: "Wasi.lk"
        case .abans: "Abans"
        case .singer: "Singer"
        case .softlogic: "Softlogic"
        case .singhagiri: "Singhagiri"
        case .odel: "Odel"
        case .moose: "Moose"
        case .coolPlanet: "Cool Planet"
        case .fashionBug: "Fashion Bug"
        case .springAndSummer: "Spring & Summer"
        case .thilakawardhana: "Thilakawardhana"
        case .kellyFelder: "Kelly Felder"
        case .shoesLK: "Shoes.lk"
        case .cleats: "Cleats.lk"
        case .bata: "Bata"
        case .perfuma: "Perfuma"
        case .theClutch: "The Clutch"
        case .brandStore: "BrandStore"
        case .hsHoldings: "HS Holdings"
        case .eser: "Eser"
        case .ratnapuraStores: "The Ratnapura Stores"
        case .gsSports: "GS Sports"
        case .cameraLK: "CameraLK"
        case .vijithaYapa: "Vijitha Yapa"
        case .toyshop: "Toyshop.lk"
        case .agc: "AGC Concept Store"
        case .clickMart: "ClickMart"
        case .wish: "Wish.lk"
        case .gameInk: "Game Ink"
        case .myTechPoint: "MyTechPoint"
        case .cameraFactory: "Camera Factory"
        case .shutterHouse: "Shutter House"
        case .greasemonkey: "Greasemonkey"
        case .maxbo: "Maxbo"
        case .elecshop: "Elecshop"
        case .myPets: "MyPets.lk"
        case .petmart: "Petmart"
        case .petBay: "PetBay"
        case .babyKingdom: "Baby Kingdom"
        case .babyCare: "BabyCare.lk"
        case .kidzCare: "KidzCare"
        }
    }
    var host: String {
        switch self {
        case .laptopLK: "laptop.lk"
        case .nanotek: "www.nanotek.lk"
        case .gameStreet: "www.gamestreet.lk"
        case .chama: "www.chamacomputers.lk"
        case .incotech: "incotech.lk"
        case .lifeMobile: "lifemobile.lk"
        case .idealz: "idealz.lk"
        case .doctorMobile: "doctormobile.lk"
        case .geniusMobile: "geniusmobile.lk"
        case .celltronics: "celltronics.lk"
        case .appleAsia: "appleasia.lk"
        case .smartMobile: "smartmobile.lk"
        case .simplyTek: "simplytek.lk"
        case .appleMe: "appleme.lk"
        case .techmart: "techmart.lk"
        case .kapruka: "www.kapruka.com"
        case .daraz: "www.daraz.lk"
        case .wasi: "www.wasi.lk"
        case .abans: "buyabans.com"
        case .singer: "www.singersl.com"
        case .softlogic: "mysoftlogic.lk"
        case .singhagiri: "singhagiri.lk"
        case .odel: "odel.lk"
        case .moose: "mooseclothingcompany.com"
        case .coolPlanet: "coolplanet.lk"
        case .fashionBug: "fashionbug.lk"
        case .springAndSummer: "springandsummer.lk"
        case .thilakawardhana: "thilakawardhana.com"
        case .kellyFelder: "kellyfelder.com"
        case .shoesLK: "shoes.lk"
        case .cleats: "cleats.lk"
        case .bata: "bata.lk"
        case .perfuma: "perfuma.lk"
        case .theClutch: "theclutch.lk"
        case .brandStore: "brandstore.lk"
        case .hsHoldings: "hsholdings.lk"
        case .eser: "www.esermarketing.lk"
        case .ratnapuraStores: "theratnapurastores.com"
        case .gsSports: "gssports.lk"
        case .cameraLK: "www.cameralk.com"
        case .vijithaYapa: "www.vijithayapa.com"
        case .toyshop: "toyshop.lk"
        case .agc: "agc.lk"
        case .clickMart: "clickmart.lk"
        case .wish: "wish.lk"
        case .gameInk: "gameink.lk"
        case .myTechPoint: "mytechpoint.lk"
        case .cameraFactory: "camerafactory.lk"
        case .shutterHouse: "shutterhouse.lk"
        case .greasemonkey: "greasemonkey.lk"
        case .maxbo: "maxbo.lk"
        case .elecshop: "elecshop.lk"
        case .myPets: "mypets.lk"
        case .petmart: "petmart.lk"
        case .petBay: "petbay.lk"
        case .babyKingdom: "babykingdom.lk"
        case .babyCare: "babycare.lk"
        case .kidzCare: "kidzcare.lk"
        }
    }
    var url: URL { URL(string: "https://\(host)")! }
    var iconName: String { "StoreIcons/\(rawValue)" }
}

enum StorePlatform: Sendable { case shopify, wooCommerce }

enum Stock: String, Codable, Sendable { case inStock, outOfStock, unknown }
enum MatchLevel: String, Codable, Sendable { case exactModel, modelFamily, nameOnly }

struct LaptopSpecs: Codable, Hashable, Sendable {
    var model: String?
    var cpu: String?
    var gpu: String?
    var ramGB: Int?
    var storageGB: Int?
    var display: String?
}

struct LaptopOffer: Identifiable, Codable, Sendable {
    var retailer: Retailer
    var title: String
    var productURL: URL
    var imageURL: URL?
    var priceLKR: Decimal?
    var cashPriceLKR: Decimal?
    var stock: Stock
    var specs: LaptopSpecs
    var fetchedAt: Date
    var match: MatchLevel = .nameOnly
    var id: String { retailer.rawValue + ":" + productURL.absoluteString }
    var displayPrice: Decimal? { cashPriceLKR ?? priceLKR }
}

struct StoreStatus: Identifiable, Sendable {
    var retailer: Retailer
    var message: String
    var id: Retailer { retailer }
}

@Model final class SearchRecord {
    var query: String
    var date: Date
    init(query: String, date: Date = .now) { self.query = query; self.date = date }
}

@Model final class OfferCache {
    @Attribute(.unique) var key: String
    var json: Data
    var date: Date
    init(key: String, json: Data, date: Date = .now) {
        self.key = key; self.json = json; self.date = date
    }
}

extension Decimal {
    var lkr: String {
        "Rs. " + formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "en_US")))
    }
}
