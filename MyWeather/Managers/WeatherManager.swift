//
//  WeatherManager.swift
//  MyWeather
//
//  Created by Rock on 15/9/2024.
//

import Foundation

enum WeatherRequestError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Set OPENWEATHER_API_KEY in the local Xcode run scheme to load live weather."
        case .httpStatus(401), .httpStatus(403):
            return "OpenWeather rejected the API key. Check that the key is active and can access this forecast."
        case .httpStatus(429):
            return "OpenWeather's request limit was reached. Try again later."
        default:
            return "The weather service couldn't complete the request. Try again shortly."
        }
    }
}

final class WeatherManager {
    private let apiKey: String?
    private let session: URLSession

    init(apiKey: String? = ProcessInfo.processInfo.environment["OPENWEATHER_API_KEY"],
         session: URLSession = .shared) {
        self.apiKey = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.session = session
    }

    func getCurrentWeather(latitude: Double, longitude: Double) async throws -> ResponseBody {
        try await fetch(endpoint: "weather", latitude: latitude, longitude: longitude)
    }

    func getWeatherForecast(latitude: Double, longitude: Double) async throws -> ForecastResponse {
        try await fetch(endpoint: "forecast", latitude: latitude, longitude: longitude)
    }

    private func fetch<Result: Decodable>(
        endpoint: String, latitude: Double, longitude: Double
    ) async throws -> Result {
        guard let apiKey, !apiKey.isEmpty else { throw WeatherRequestError.missingAPIKey }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.openweathermap.org"
        components.path = "/data/2.5/\(endpoint)"
        components.queryItems = [
            URLQueryItem(name: "lat", value: String(latitude)),
            URLQueryItem(name: "lon", value: String(longitude)),
            URLQueryItem(name: "appid", value: apiKey),
            URLQueryItem(name: "units", value: "metric"),
        ]
        guard let url = components.url else { throw WeatherRequestError.invalidURL }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw WeatherRequestError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw WeatherRequestError.httpStatus(http.statusCode)
        }
        return try JSONDecoder().decode(Result.self, from: data)
    }
}

// Model of the forecast response body we get from calling the OpenWeather API
struct ForecastResponse: Decodable {
    var cod: String
    var message: Int
    var cnt: Int
    var list: [Forecast]
    var city: City
    
    struct Forecast: Decodable {
        var dt: Int
        var main: MainResponse
        var weather: [WeatherResponse]
        var clouds: CloudsResponse
        var wind: WindResponse
        var visibility: Int
        var pop: Double
        var rain: RainResponse?
        var sys: SysResponse
        var dt_txt: String
    }
    
    struct City: Decodable {
        var id: Int
        var name: String
        var coord: Coord
        var country: String
        var population: Int
        var timezone: Int
        var sunrise: Int
        var sunset: Int
    }
    
    struct Coord: Decodable {
        var lat: Double
        var lon: Double
    }
}

struct MainResponse: Decodable {
    var temp: Double
    var feels_like: Double
    var temp_min: Double
    var temp_max: Double
    var pressure: Int
    var humidity: Int
    var sea_level: Int?
    var grnd_level: Int?
    var temp_kf: Double?
}

struct WeatherResponse: Decodable {
    var id: Int
    var main: String
    var description: String
    var icon: String
}

struct WindResponse: Decodable {
    var speed: Double
    var deg: Int
    var gust: Double?
}

struct CloudsResponse: Decodable {
    var all: Int
}

struct RainResponse: Decodable {
    var three_h: Double?
    
    enum CodingKeys: String, CodingKey {
        case three_h = "3h"
    }
}

struct SysResponse: Decodable {
    var pod: String
}

// Model of the response body we get from calling the OpenWeather API
struct ResponseBody: Decodable {
    var coord: CoordinatesResponse
    var weather: [WeatherResponse]
    var main: MainResponse
    var name: String
    var wind: WindResponse
    var visibility: Int
    var clouds: CloudsResponse
    var sys: SysResponse // Add this property
    
    struct CoordinatesResponse: Decodable {
        var lon: Double
        var lat: Double
    }
    
    struct WeatherResponse: Decodable {
        var id: Double
        var main: String
        var description: String
        var icon: String
    }
    
    struct MainResponse: Decodable {
        var temp: Double
        var feels_like: Double
        var temp_min: Double
        var temp_max: Double
        var pressure: Double
        var humidity: Double
    }
    
    struct WindResponse: Decodable {
        var speed: Double
        var deg: Double
    }

    struct CloudsResponse: Decodable {
        var all: Int
    }

    struct SysResponse: Decodable { // Add this struct
        var sunrise: Double
        var sunset: Double
    }
}

extension ResponseBody.MainResponse {
    var feelsLike: Double { return feels_like }
    var tempMin: Double { return temp_min }
    var tempMax: Double { return temp_max }
}

extension ResponseBody {
    var conditionLabel: String {
        weather.lazy.map(\.main)
            .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            ?? "Conditions unavailable"
    }

    func feelsLikeLabel(locale: Locale = .current) -> String {
        let rounded = main.feelsLike.rounded()
        let temperature = rounded == 0 ? 0 : rounded
        return temperature.formatted(.number.precision(.fractionLength(0)).locale(locale)) + "°"
    }
}
