import SwiftUI

struct Visit: Codable, Identifiable {
    let id: UUID
    let title: String
    let store: String
    let price: Decimal?
    let suggestion: Decimal?
    var later: Date?
}

@MainActor final class SavingsLedger: ObservableObject {
    private struct Records: Codable {
        var visits: [Visit] = []
        var reports: [String: Int] = [:]
        var sent: Set<String> = []
    }
    private static let key = "pricepilot.savings.v1"
    @Published private var records = UserDefaults.standard.data(forKey: key)
        .flatMap { try? JSONDecoder().decode(Records.self, from: $0) } ?? Records()
    @Published var prompt: Visit?
    @Published var community: Int?
    var left = true
    private var syncing = false
    var total: Int { records.reports.values.reduce(0, +) }

    private func save() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    func begin(_ offer: LaptopOffer, _ suggestion: Decimal?) -> Visit {
        let visit = Visit(id: UUID(), title: offer.title, store: offer.retailer.name,
                          price: offer.displayPrice, suggestion: suggestion)
        records.visits.insert(visit, at: 0)
        left = false
        save()
        return visit
    }

    func reject(_ visit: Visit) {
        records.visits.removeAll { $0.id == visit.id }
        if prompt?.id == visit.id { prompt = nil }
        save()
    }

    func resume() {
        guard left else { return }
        left = false
        if prompt == nil {
            prompt = records.visits.first { ($0.later ?? .distantPast) <= Date.now }
        }
        Task { await sync() }
    }

    func finish(_ visit: Visit, amount: Int? = nil, later: Bool = false) {
        guard let i = records.visits.firstIndex(where: { $0.id == visit.id }) else { return }
        if later {
            records.visits[i].later = Date.now.addingTimeInterval(86400)
        } else {
            records.visits.remove(at: i)
            if let amount { records.reports[visit.id.uuidString] = amount }
        }
        save()
        prompt = nil
        Task { await sync() }
    }

    private func sync() async {
        guard !syncing, let file = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist"),
              let config = NSDictionary(contentsOf: file),
              let project = config["PROJECT_ID"] as? String, let key = config["API_KEY"] as? String,
              let endpoint = URL(string: "https://us-central1-" + project + ".cloudfunctions.net/savings")
        else { return }
        syncing = true
        defer { syncing = false }
        do {
            var token: String?
            while let entry = records.reports.first(where: { !records.sent.contains($0.key) }) {
                if token == nil {
                    guard let url = URL(string: "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=" + key) else { return }
                    var auth = URLRequest(url: url)
                    auth.httpMethod = "POST"
                    auth.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    auth.httpBody = Data(#"{"returnSecureToken":true}"#.utf8)
                    let (data, _) = try await URLSession.shared.data(for: auth)
                    token = (try JSONSerialization.jsonObject(with: data) as? [String: Any])?["idToken"] as? String
                }
                guard let token else { return }
                var request = URLRequest(url: endpoint)
                request.httpMethod = "POST"
                request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try JSONSerialization.data(withJSONObject: ["id": entry.key, "amount": entry.value])
                let (_, response) = try await URLSession.shared.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 204 else { return }
                records.sent.insert(entry.key)
                save()
            }
            let (data, response) = try await URLSession.shared.data(from: endpoint)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return }
            let value = try JSONDecoder().decode([String: Int].self, from: data)
            withAnimation { community = value["total"] }
        } catch { community = nil }
    }
}
