import Foundation

struct CarData: Decodable {
    var soc: Double?
    var range_km: Double?
    var charging: Bool?
    var charge_power_kw: Double?
    var speed_kmh: Double?
    var odometer_km: Double?
    var avg_consumption: Double?
    var tyre_kpa: [Double]?
    var battery_temp: [Double]?
    var update_time: String?
    var battery_health: String?
    var battery_advice: String?
    var cell_diff_mv: Double?
    var cell_min: Double?
    var cell_max: Double?
    var cell_voltages: [Double]?
    var probe_temps: [Double]?
    var pack_voltage: Double?
    var cabin_temp: Double?
    var humidity: Double?
    var pm25: Double?
    var sentry: Int?
    var ac_status: Int?
    var steering_heat: Int?
}

enum CarAPI {
    static let url = URL(string: "https://guaidao.tailbceda3.ts.net/deepal")!
    static func fetch() async throws -> CarData {
        var req = URLRequest(url: url)
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.timeoutInterval = 15
        let (data, _) = try await URLSession.shared.data(for: req)
        return try JSONDecoder().decode(CarData.self, from: data)
    }
}
