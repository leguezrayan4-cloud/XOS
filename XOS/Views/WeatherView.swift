import SwiftUI

/// Application Météo XOS en direct (Open-Meteo, sans clé API)
/// - Recherche de ville via géocodage Open-Meteo
/// - Température actuelle, ressenti, vent, humidité, prévisions heure par heure et 7 jours
/// - Style 1 (verre fumé asymétrique)
struct WeatherView: View {
    @EnvironmentObject var s: XOSState

    @State private var data: XOSWeatherData? = nil
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var showCitySearch = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                headerBar

                ScrollView {
                    VStack(spacing: 16) {
                        if isLoading && data == nil {
                            loadingCard
                        } else if let errorMessage, data == nil {
                            errorCard(message: errorMessage)
                        } else if let weather = data {
                            heroCard(weather)
                            metricsRow(weather)
                            if !weather.hourly.isEmpty {
                                hourlyCard(weather.hourly)
                            }
                            if !weather.daily.isEmpty {
                                dailyCard(weather.daily)
                            }
                            attributionFooter
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 42)
                }
                .scrollIndicators(.hidden)
                .refreshable {
                    await fetchWeather()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: "\(s.weatherLat),\(s.weatherLon)") {
            await fetchWeather()
        }
        .sheet(isPresented: $showCitySearch) {
            WeatherCitySearchSheet { name, lat, lon in
                s.setWeatherLocation(city: name, lat: lat, lon: lon)
                showCitySearch = false
            }
            .environmentObject(s)
            .preferredColorScheme(s.isDark ? .dark : .light)
            .environment(\.colorScheme, s.isDark ? .dark : .light)
        }
    }

    private var headerBar: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                    s.goHome()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                    Text(s.t("Accueil", "Home"))
                        .font(.subheadline.weight(.medium))
                }
                .foregroundStyle(s.accentColor)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(s.t("Météo", "Weather"))
                .font(.headline.weight(.semibold))

            Spacer()

            HStack(spacing: 8) {
                Button {
                    Task { await fetchWeather() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))

                Button {
                    showCitySearch = true
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    private var loadingCard: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(s.accentColor)
            Text(s.t("Chargement de la météo…", "Loading weather…"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 28, sharp: 6)
    }

    private func errorCard(message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(s.accentColor)
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button {
                Task { await fetchWeather() }
            } label: {
                Text(s.t("Réessayer", "Retry"))
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 22)
                    .frame(height: 42)
            }
            .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 16, sharp: 4))
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 28, sharp: 6)
    }

    private func heroCard(_ w: XOSWeatherData) -> some View {
        VStack(spacing: 10) {
            HStack {
                Label(s.weatherCity, systemImage: "mappin.and.ellipse")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.accentColor)
                Spacer()
                Text(w.updatedAtText(fr: s.language == .fr))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .center, spacing: 18) {
                Image(systemName: weatherSymbol(code: w.weatherCode, isDay: w.isDay))
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(s.accentColor)
                    .symbolRenderingMode(.hierarchical)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Int(w.temperature.rounded()))°")
                        .font(.system(size: 62, weight: .thin, design: .rounded))
                        .monospacedDigit()
                    Text(weatherLabel(code: w.weatherCode, fr: s.language == .fr))
                        .font(.subheadline.weight(.medium))
                        .opacity(0.82)
                }
                Spacer()
            }
            .padding(.top, 4)

            if let today = w.daily.first {
                HStack(spacing: 14) {
                    Text("\(s.t("Min", "Low")) \(Int(today.minTemp.rounded()))°")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text("\(s.t("Max", "High")) \(Int(today.maxTemp.rounded()))°")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 30, sharp: 6, glowIntensity: 1.15)
    }

    private func metricsRow(_ w: XOSWeatherData) -> some View {
        HStack(spacing: 10) {
            metricTile(title: s.t("Ressenti", "Feels like"), value: "\(Int(w.apparentTemp.rounded()))°", icon: "thermometer.medium")
            metricTile(title: s.t("Vent", "Wind"), value: "\(Int(w.windSpeed.rounded())) km/h", icon: "wind")
            metricTile(title: s.t("Humidité", "Humidity"), value: "\(w.humidity)%", icon: "humidity.fill")
        }
    }

    private func metricTile(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(s.accentColor)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 5, glowIntensity: 0.7)
    }

    private func hourlyCard(_ items: [XOSHourlyWeather]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(s.t("Prochaines heures", "Next hours"))
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .tracking(1)
                .opacity(0.6)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(items) { h in
                        VStack(spacing: 8) {
                            Text(h.hourLabel)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                            Image(systemName: weatherSymbol(code: h.code, isDay: true))
                                .font(.system(size: 18))
                                .foregroundStyle(s.accentColor)
                            Text("\(Int(h.temp.rounded()))°")
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                        }
                        .frame(width: 48)
                        .padding(.vertical, 8)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.8)
    }

    private func dailyCard(_ days: [XOSDailyWeather]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(s.t("Prévisions 7 jours", "7-day forecast"))
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .tracking(1)
                .opacity(0.6)

            ForEach(days) { d in
                HStack(spacing: 12) {
                    Text(d.dayLabel(fr: s.language == .fr))
                        .font(.subheadline.weight(.medium))
                        .frame(width: 82, alignment: .leading)

                    Image(systemName: weatherSymbol(code: d.code, isDay: true))
                        .font(.subheadline)
                        .foregroundStyle(s.accentColor)
                        .frame(width: 28)

                    Spacer()

                    Text("\(Int(d.minTemp.rounded()))°")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .frame(width: 34, alignment: .trailing)

                    Text("\(Int(d.maxTemp.rounded()))°")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .frame(width: 34, alignment: .trailing)
                }
                .padding(.vertical, 4)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.8)
    }

    private var attributionFooter: some View {
        Text(s.t("Données en direct : Open-Meteo", "Live data: Open-Meteo"))
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.top, 4)
    }

    private func fetchWeather() async {
        isLoading = true
        errorMessage = nil
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(s.weatherLat)&longitude=\(s.weatherLon)&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=7"
        guard let url = URL(string: urlStr) else {
            isLoading = false
            errorMessage = s.t("Adresse météo invalide.", "Invalid weather URL.")
            return
        }
        do {
            let (raw, resp) = try await URLSession.shared.data(from: url)
            guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                isLoading = false
                errorMessage = s.t("Service météo indisponible pour le moment.", "Weather service unavailable right now.")
                return
            }
            let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: raw)
            let parsed = XOSWeatherData.from(decoded)
            await MainActor.run {
                self.data = parsed
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                self.errorMessage = s.t("Impossible de charger la météo. Vérifie ta connexion Internet.", "Unable to load weather. Check your Internet connection.")
            }
        }
    }

    private func weatherSymbol(code: Int, isDay: Bool) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55, 56, 57: return "cloud.drizzle.fill"
        case 61, 63, 65, 66, 67: return "cloud.rain.fill"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
        case 80, 81, 82: return "cloud.heavyrain.fill"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }

    private func weatherLabel(code: Int, fr: Bool) -> String {
        switch code {
        case 0: return fr ? "Ciel dégagé" : "Clear sky"
        case 1: return fr ? "Peu nuageux" : "Mainly clear"
        case 2: return fr ? "Partiellement nuageux" : "Partly cloudy"
        case 3: return fr ? "Couvert" : "Overcast"
        case 45, 48: return fr ? "Brouillard" : "Fog"
        case 51, 53, 55, 56, 57: return fr ? "Bruine" : "Drizzle"
        case 61, 63, 65, 66, 67: return fr ? "Pluie" : "Rain"
        case 71, 73, 75, 77, 85, 86: return fr ? "Neige" : "Snow"
        case 80, 81, 82: return fr ? "Averses" : "Showers"
        case 95, 96, 99: return fr ? "Orage" : "Thunderstorm"
        default: return fr ? "Variable" : "Variable"
        }
    }
}

// MARK: - Recherche de ville
private struct WeatherCitySearchSheet: View {
    @EnvironmentObject var s: XOSState
    @Environment(\.dismiss) private var dismiss
    let onSelect: (String, Double, Double) -> Void

    @State private var query = ""
    @State private var results: [GeocodingCity] = []
    @State private var isSearching = false
    @State private var searchError: String? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .opacity(0.55)
                    TextField(s.t("Rechercher une ville…", "Search a city…"), text: $query)
                        .submitLabel(.search)
                        .onSubmit {
                            Task { await search() }
                        }
                    if isSearching {
                        ProgressView().scaleEffect(0.8)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.65)
                .padding(.horizontal, 18)

                if let searchError {
                    Text(searchError)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 20)
                }

                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(results) { city in
                            Button {
                                onSelect(city.name, city.latitude, city.longitude)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(city.name)
                                            .font(.subheadline.weight(.semibold))
                                        Text([city.admin1, city.country].compactMap { $0 }.joined(separator: ", "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(s.accentColor)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 18, sharp: 4, glowIntensity: 0.6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            }
            .padding(.top, 12)
            .background((s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")).ignoresSafeArea())
            .navigationTitle(s.t("Choisir une ville", "Choose a city"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.t("Fermer", "Close")) { dismiss() }
                        .foregroundStyle(s.accentColor)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.t("OK", "Go")) {
                        Task { await search() }
                    }
                    .foregroundStyle(s.accentColor)
                }
            }
        }
    }

    private func search() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return }
        isSearching = true
        searchError = nil
        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trimmed
        let lang = s.language == .fr ? "fr" : "en"
        guard let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encoded)&count=8&language=\(lang)&format=json") else {
            isSearching = false
            return
        }
        do {
            let (raw, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(GeocodingResponse.self, from: raw)
            await MainActor.run {
                self.results = decoded.results ?? []
                if self.results.isEmpty {
                    self.searchError = s.t("Aucune ville trouvée.", "No city found.")
                }
                self.isSearching = false
            }
        } catch {
            await MainActor.run {
                self.searchError = s.t("Recherche impossible hors ligne.", "Search unavailable offline.")
                self.isSearching = false
            }
        }
    }
}

// MARK: - Modèles Open-Meteo
private struct OpenMeteoResponse: Decodable {
    let current: CurrentBlock
    let hourly: HourlyBlock?
    let daily: DailyBlock?

    struct CurrentBlock: Decodable {
        let temperature_2m: Double
        let relative_humidity_2m: Int
        let apparent_temperature: Double
        let is_day: Int
        let weather_code: Int
        let wind_speed_10m: Double
    }
    struct HourlyBlock: Decodable {
        let time: [String]
        let temperature_2m: [Double]
        let weather_code: [Int]
    }
    struct DailyBlock: Decodable {
        let time: [String]
        let weather_code: [Int]
        let temperature_2m_max: [Double]
        let temperature_2m_min: [Double]
    }
}

private struct XOSHourlyWeather: Identifiable {
    let id: String
    let hourLabel: String
    let temp: Double
    let code: Int
}

private struct XOSDailyWeather: Identifiable {
    let id: String
    let dateString: String
    let minTemp: Double
    let maxTemp: Double
    let code: Int

    func dayLabel(fr: Bool) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        guard let date = df.date(from: dateString) else { return dateString }
        if Calendar.current.isDateInToday(date) {
            return fr ? "Aujourd’hui" : "Today"
        }
        let out = DateFormatter()
        out.locale = Locale(identifier: fr ? "fr_FR" : "en_US")
        out.dateFormat = "EEE d"
        return out.string(from: date).capitalized
    }
}

private struct XOSWeatherData {
    let temperature: Double
    let apparentTemp: Double
    let humidity: Int
    let windSpeed: Double
    let weatherCode: Int
    let isDay: Bool
    let hourly: [XOSHourlyWeather]
    let daily: [XOSDailyWeather]
    let updatedAt: Date

    func updatedAtText(fr: Bool) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return (fr ? "Mis à jour " : "Updated ") + f.string(from: updatedAt)
    }

    static func from(_ r: OpenMeteoResponse) -> XOSWeatherData {
        var hourlyItems: [XOSHourlyWeather] = []
        if let h = r.hourly {
            let parser = DateFormatter()
            parser.dateFormat = "yyyy-MM-dd'T'HH:mm"
            let now = Date()
            let count = min(h.time.count, min(h.temperature_2m.count, h.weather_code.count))
            for i in 0..<count {
                if let d = parser.date(from: h.time[i]), d >= now.addingTimeInterval(-3600) {
                    let hourText = String(h.time[i].suffix(5))
                    hourlyItems.append(XOSHourlyWeather(id: h.time[i], hourLabel: hourText, temp: h.temperature_2m[i], code: h.weather_code[i]))
                    if hourlyItems.count >= 12 { break }
                }
            }
        }

        var dailyItems: [XOSDailyWeather] = []
        if let d = r.daily {
            let count = min(d.time.count, min(d.temperature_2m_min.count, min(d.temperature_2m_max.count, d.weather_code.count)))
            for i in 0..<count {
                dailyItems.append(XOSDailyWeather(
                    id: d.time[i],
                    dateString: d.time[i],
                    minTemp: d.temperature_2m_min[i],
                    maxTemp: d.temperature_2m_max[i],
                    code: d.weather_code[i]
                ))
            }
        }

        return XOSWeatherData(
            temperature: r.current.temperature_2m,
            apparentTemp: r.current.apparent_temperature,
            humidity: r.current.relative_humidity_2m,
            windSpeed: r.current.wind_speed_10m,
            weatherCode: r.current.weather_code,
            isDay: r.current.is_day == 1,
            hourly: hourlyItems,
            daily: dailyItems,
            updatedAt: Date()
        )
    }
}

private struct GeocodingResponse: Decodable {
    let results: [GeocodingCity]?
}

private struct GeocodingCity: Identifiable, Decodable {
    let id: Int
    let name: String
    let latitude: Double
    let longitude: Double
    let country: String?
    let admin1: String?
}
