import Foundation

private final class StubWeatherProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let client,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme == "https", components.host == "api.openweathermap.org",
              let query = components.queryItems,
              query.first(where: { $0.name == "lat" })?.value == "-34.9",
              query.first(where: { $0.name == "units" })?.value == "metric",
              let key = query.first(where: { $0.name == "appid" })?.value else {
            preconditionFailure("Malformed OpenWeather request")
        }
        let file: String
        switch url.path {
        case "/data/2.5/weather": file = "weather"
        case "/data/2.5/forecast": file = "forecast"
        default: preconditionFailure("Unexpected endpoint")
        }
        let status: Int
        switch key {
        case "readable&stub": status = 200
        case "stub-unauthorized": status = 401
        case "stub-limited": status = 429
        default: preconditionFailure("Unexpected key or network request without configuration")
        }
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
        client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        if status == 200 {
            let data = try! Data(contentsOf: URL(fileURLWithPath: "docs/demo-capture/\(file).json"))
            client.urlProtocol(self, didLoad: data)
        } else {
            client.urlProtocol(self, didLoad: Data("{}".utf8))
        }
        client.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@main
struct WeatherClientTests {
    static func main() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubWeatherProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        let weather = WeatherManager(apiKey: "  readable&stub\n", session: session)
        let current = try await weather.getCurrentWeather(latitude: -34.9, longitude: 138.6)
        let forecast = try await weather.getWeatherForecast(latitude: -34.9, longitude: 138.6)
        precondition(!current.name.isEmpty && !forecast.list.isEmpty)

        let locale = Locale(identifier: "en_US")
        precondition(current.conditionLabel == current.weather.first?.main)
        var cold = current
        cold.main.feels_like = -7.6
        cold.weather = []
        precondition(cold.feelsLikeLabel(locale: locale) == "-8°")
        precondition(cold.conditionLabel == "Conditions unavailable")
        cold.weather = [.init(id: 0, main: " ", description: "", icon: "")]
        precondition(cold.conditionLabel == "Conditions unavailable")
        for (value, label) in [(12.3, "12°"), (-0.2, "0°"), (0.0, "0°")] {
            cold.main.feels_like = value
            precondition(cold.feelsLikeLabel(locale: locale) == label)
        }

        for key in [nil, "  "] {
            let unconfigured = WeatherManager(apiKey: key, session: session)
            do {
                _ = try await unconfigured.getCurrentWeather(latitude: -34.9, longitude: 138.6)
                preconditionFailure("Missing configuration should fail before requesting")
            } catch WeatherRequestError.missingAPIKey {}
        }

        for (key, expectedCode) in [("stub-unauthorized", 401), ("stub-limited", 429)] {
            let rejected = WeatherManager(apiKey: key, session: session)
            do {
                _ = try await rejected.getWeatherForecast(latitude: -34.9, longitude: 138.6)
                preconditionFailure("Expected HTTP \(expectedCode)")
            } catch WeatherRequestError.httpStatus(let actualCode) {
                precondition(actualCode == expectedCode)
            }
        }

        print("Weather request checks passed")
    }
}
