import SwiftUI

struct CalculatorView: View {
    @EnvironmentObject var s: XOSState
    @State private var expression: String = ""
    @State private var display: String = "0"
    @State private var isScientific: Bool = false
    @State private var isDegrees: Bool = true
    @State private var showHistory: Bool = false
    @State private var justEvaluated: Bool = false

    private let basicRows: [[String]] = [
        ["AC", "⌫", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "−"],
        ["1", "2", "3", "+"],
        ["±", "0", ".", "="]
    ]

    private let sciRows: [[String]] = [
        ["sin", "cos", "tan", "π", "e"],
        ["ln", "log", "√", "x²", "^"],
        ["(", ")", "1/x", "x!", "DEG"]
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: s.isDark
                    ? [Color(hex: "07080c"), Color(hex: "101522"), Color(hex: "07080c")]
                    : [Color(hex: "f4f6fb"), Color(hex: "e9eef7"), Color(hex: "f4f6fb")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                topBar

                Spacer(minLength: 4)

                // Carte d'affichage glassmorphism
                VStack(alignment: .trailing, spacing: 8) {
                    Text(expression.isEmpty ? " " : expression)
                        .font(.system(size: 18, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                    Text(display)
                        .font(.system(size: isScientific ? 46 : 56, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.35)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 22)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 30, sharp: 6, glowIntensity: 0.95)
                .padding(.horizontal, 18)

                // Clavier scientifique (dépliable)
                if isScientific {
                    VStack(spacing: 8) {
                        ForEach(sciRows, id: \.self) { row in
                            HStack(spacing: 8) {
                                ForEach(row, id: \.self) { key in
                                    sciButton(key)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Clavier principal
                VStack(spacing: 10) {
                    ForEach(basicRows, id: \.self) { row in
                        HStack(spacing: 10) {
                            ForEach(row, id: \.self) { key in
                                calcButton(key)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 22)
            }
        }
        .sheet(isPresented: $showHistory) {
            historySheet
                .preferredColorScheme(s.isDark ? .dark : .light)
                .environment(\.colorScheme, s.isDark ? .dark : .light)
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                    s.goHome()
                }
            } label: {
                Label(s.t("Accueil", "Home"), systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.accentColor)
            }
            .buttonStyle(.plain)

            Spacer()

            // Bascule Basique / Scientifique
            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                    isScientific.toggle()
                }
            } label: {
                Label(isScientific ? s.t("Scientifique", "Scientific") : s.t("Basique", "Basic"),
                      systemImage: isScientific ? "function" : "plus.forwardslash.minus")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(glassStroke, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                showHistory = true
            } label: {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(s.accentColor)
                    .frame(width: 34, height: 34)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(glassStroke, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }

    private func sciButton(_ key: String) -> some View {
        let label = key == "DEG" ? (isDegrees ? "DEG" : "RAD") : key
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            handleKey(key)
        } label: {
            Text(label)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(key == "DEG" ? s.accentColor : .primary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(glassStroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func calcButton(_ key: String) -> some View {
        let isOp = ["÷", "×", "−", "+", "="].contains(key)
        let isUtil = ["AC", "⌫", "%"].contains(key)
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            handleKey(key)
        } label: {
            Text(key)
                .font(.system(size: isOp ? 26 : 22, weight: isOp ? .semibold : .medium, design: .rounded))
                .foregroundStyle(isOp ? Color.white : (isUtil ? s.accentColor : .primary))
                .frame(maxWidth: .infinity)
                .frame(height: isScientific ? 56 : 66)
                .background(
                    Group {
                        if key == "=" {
                            XOSAsymmetricShape(corner: 20, sharp: 5).fill(s.accentColor)
                        } else if isOp {
                            XOSAsymmetricShape(corner: 20, sharp: 5).fill(s.accentColor.opacity(0.86))
                        } else {
                            XOSAsymmetricShape(corner: 20, sharp: 5).fill(
                                LinearGradient(
                                    colors: s.isDark
                                        ? [Color(hex: "1d212b"), Color(hex: "101218")]
                                        : [Color.white, Color(hex: "e9eef5")],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        }
                    }
                )
                .overlay(
                    XOSAsymmetricShape(corner: 20, sharp: 5)
                        .stroke(
                            isOp ? Color.white.opacity(0.28) : (s.isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.08)),
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
    }

    private var historySheet: some View {
        NavigationStack {
            Group {
                if s.calcHistory.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "clock")
                            .font(.system(size: 36, weight: .ultraLight))
                            .foregroundStyle(.secondary)
                        Text(s.t("Aucun calcul enregistré", "No calculations yet"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(s.calcHistory) { item in
                        Button {
                            expression = item.expression
                            display = item.result
                            justEvaluated = true
                            showHistory = false
                        } label: {
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(item.expression)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("= \(item.result)")
                                    .font(.title3.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(.primary)
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle(s.t("Historique", "History"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.t("Fermer", "Close")) { showHistory = false }
                }
                if !s.calcHistory.isEmpty {
                    ToolbarItem(placement: .destructiveAction) {
                        Button(s.t("Effacer", "Clear")) { s.clearCalcHistory() }
                    }
                }
            }
        }
    }

    private var glassStroke: Color {
        s.isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)
    }

    // MARK: - Logique & évaluation
    private func handleKey(_ key: String) {
        switch key {
        case "AC":
            expression = ""
            display = "0"
            justEvaluated = false
        case "⌫":
            if justEvaluated {
                expression = ""
                display = "0"
                justEvaluated = false
            } else if !expression.isEmpty {
                expression.removeLast()
                display = expression.isEmpty ? "0" : expression
            }
        case "DEG":
            isDegrees.toggle()
        case "±":
            if let v = Double(display.replacingOccurrences(of: ",", with: ".")) {
                let negated = -v
                let txt = formatNumber(negated)
                display = txt
                expression = txt
            }
        case "%":
            if let v = XOSCalcEngine.evaluate(expression.isEmpty ? display : expression, isDegrees: isDegrees) {
                let res = v / 100.0
                display = formatNumber(res)
                expression = display
                justEvaluated = true
            }
        case "x²":
            if let v = XOSCalcEngine.evaluate(expression.isEmpty ? display : expression, isDegrees: isDegrees) {
                let res = v * v
                saveResult(expr: "(\(expression.isEmpty ? display : expression))²", val: res)
            }
        case "1/x":
            if let v = XOSCalcEngine.evaluate(expression.isEmpty ? display : expression, isDegrees: isDegrees), v != 0 {
                saveResult(expr: "1/(\(expression.isEmpty ? display : expression))", val: 1.0 / v)
            } else {
                display = s.t("Erreur", "Error")
            }
        case "x!":
            if let v = XOSCalcEngine.evaluate(expression.isEmpty ? display : expression, isDegrees: isDegrees), v >= 0, v <= 20, floor(v) == v {
                var acc = 1.0
                let n = Int(v)
                if n > 1 { for i in 2...n { acc *= Double(i) } }
                saveResult(expr: "\(n)!", val: acc)
            } else {
                display = s.t("Erreur", "Error")
            }
        case "sin", "cos", "tan", "ln", "log", "√":
            if justEvaluated { expression = ""; justEvaluated = false }
            expression += "\(key)("
            display = expression
        case "=":
            guard !expression.isEmpty else { return }
            if let val = XOSCalcEngine.evaluate(expression, isDegrees: isDegrees) {
                saveResult(expr: expression, val: val)
            } else {
                display = s.t("Erreur", "Error")
            }
        default:
            if justEvaluated {
                if ["+", "−", "×", "÷", "^"].contains(key) {
                    expression = display
                } else {
                    expression = ""
                }
                justEvaluated = false
            }
            expression += key
            display = expression
        }
    }

    private func saveResult(expr: String, val: Double) {
        if val.isNaN || val.isInfinite {
            display = s.t("Erreur", "Error")
            return
        }
        let formatted = formatNumber(val)
        s.addCalcHistory(expression: expr, result: formatted)
        expression = expr
        display = formatted
        justEvaluated = true
    }

    private func formatNumber(_ val: Double) -> String {
        if abs(val) < 1e-12 { return "0" }
        if abs(val) >= 1e12 || (abs(val) > 0 && abs(val) < 1e-7) {
            return String(format: "%.6g", val)
        }
        if floor(val) == val {
            return String(format: "%.0f", val)
        }
        let str = String(format: "%.8f", val)
        var trimmed = str
        while trimmed.hasSuffix("0") { trimmed.removeLast() }
        if trimmed.hasSuffix(".") { trimmed.removeLast() }
        return trimmed
    }
}

// MARK: - Moteur mathématique récursif sûr (utilisé aussi par X-AI)
enum XOSCalcEngine {
    static func evaluate(_ raw: String, isDegrees: Bool = true) -> Double? {
        var s = raw
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "π", with: "(\(Double.pi))")
            .replacingOccurrences(of: "√", with: "sqrt")
        // Replace standalone e constant safely without touching letters
        s = s.replacingOccurrences(of: "e", with: "(\(M_E))")
        var parser = Parser(chars: Array(s), isDegrees: isDegrees)
        guard let result = parser.parseExpression(), parser.index == parser.chars.count else {
            return nil
        }
        return result
    }

    private struct Parser {
        let chars: [Character]
        let isDegrees: Bool
        var index: Int = 0

        mutating func peek() -> Character? {
            index < chars.count ? chars[index] : nil
        }

        mutating func consume() -> Character? {
            guard index < chars.count else { return nil }
            let c = chars[index]
            index += 1
            return c
        }

        mutating func parseExpression() -> Double? {
            guard var val = parseTerm() else { return nil }
            while let c = peek(), c == "+" || c == "-" {
                _ = consume()
                guard let rhs = parseTerm() else { return nil }
                val = c == "+" ? (val + rhs) : (val - rhs)
            }
            return val
        }

        mutating func parseTerm() -> Double? {
            guard var val = parsePower() else { return nil }
            while let c = peek(), c == "*" || c == "/" {
                _ = consume()
                guard let rhs = parsePower() else { return nil }
                if c == "/" {
                    if rhs == 0 { return Double.nan }
                    val /= rhs
                } else {
                    val *= rhs
                }
            }
            return val
        }

        mutating func parsePower() -> Double? {
            guard var base = parseUnary() else { return nil }
            if peek() == "^" {
                _ = consume()
                guard let exp = parsePower() else { return nil }
                base = pow(base, exp)
            }
            return base
        }

        mutating func parseUnary() -> Double? {
            if peek() == "+" {
                _ = consume()
                return parseUnary()
            }
            if peek() == "-" {
                _ = consume()
                guard let v = parseUnary() else { return nil }
                return -v
            }
            return parsePrimary()
        }

        mutating func parsePrimary() -> Double? {
            guard let c = peek() else { return nil }
            if c == "(" {
                _ = consume()
                guard let v = parseExpression() else { return nil }
                if peek() == ")" { _ = consume() }
                return v
            }
            if c.isNumber || c == "." {
                var num = ""
                while let ch = peek(), ch.isNumber || ch == "." {
                    num.append(ch)
                    _ = consume()
                }
                return Double(num)
            }
            if c.isLetter {
                var ident = ""
                while let ch = peek(), ch.isLetter {
                    ident.append(ch)
                    _ = consume()
                }
                guard let arg = parsePrimary() else { return nil }
                let rad = isDegrees ? (arg * Double.pi / 180.0) : arg
                switch ident {
                case "sin": return sin(rad)
                case "cos": return cos(rad)
                case "tan": return tan(rad)
                case "ln": return arg > 0 ? log(arg) : Double.nan
                case "log": return arg > 0 ? log10(arg) : Double.nan
                case "sqrt": return arg >= 0 ? sqrt(arg) : Double.nan
                default: return nil
                }
            }
            return nil
        }
    }
}
