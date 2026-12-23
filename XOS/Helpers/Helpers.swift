import SwiftUI
import Foundation

extension Color {
    init(hex: String) {
        let v = UInt64(hex, radix: 16) ?? 0
        self.init(
            red: Double((v >> 16) & 0xFF) / 255,
            green: Double((v >> 8) & 0xFF) / 255,
            blue: Double(v & 0xFF) / 255
        )
    }
}

func xTime(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "fr_FR")
    f.dateFormat = "HH:mm"
    return f.string(from: d)
}

func xDate(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "fr_FR")
    f.dateFormat = "EEEE d MMMM"
    return f.string(from: d).capitalized
}

func aiReply(_ q: String) -> String {
    let s = q.lowercased()
    if s.contains("heure") { return "Il est \(xTime(Date())) ⏰" }
    if s.contains("bonjour") || s.contains("salut") || s.contains("hello") { return "Hello 👋 On fait quoi aujourd’hui ?" }
    if s.contains("xos") { return "XOS, c’est un OS qui se parcourt comme un espace. Demande-moi comment marche un geste 🌀" }
    return "Bonne question 🤔 Je suis une maquette pour l’instant, mais je sais répondre sur XOS et l’heure."
}
