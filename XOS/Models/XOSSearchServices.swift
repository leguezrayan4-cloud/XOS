import Foundation
import Contacts

/// Suggestions de recherche web (même source que la plupart des navigateurs)
enum XOSWebSuggest {
    static func fetch(_ query: String) async -> [String] {
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://suggestqueries.google.com/complete/search?client=firefox&q=\(encoded)") else {
            return []
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [Any],
                  json.count > 1,
                  let list = json[1] as? [String] else { return [] }
            return Array(list.prefix(4))
        } catch {
            return []
        }
    }
}

/// Recherche dans les contacts du téléphone (demande l'autorisation la première fois)
enum XOSContactSearch {
    static func search(_ query: String) async -> [CNContact] {
        let store = CNContactStore()
        let status = CNContactStore.authorizationStatus(for: .contacts)
        if status == .notDetermined {
            let granted = (try? await store.requestAccess(for: .contacts)) ?? false
            guard granted else { return [] }
        } else if status != .authorized {
            return []
        }
        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor
        ]
        let predicate = CNContact.predicateForContacts(matchingName: query)
        let found = (try? store.unifiedContacts(matching: predicate, keysToFetch: keys)) ?? []
        return Array(found.prefix(4))
    }
}
