import SwiftUI

@main
struct DeepalApp: App {
    var body: some Scene { WindowGroup {
            TabView {
                ContentView().tabItem { Label("仪表", systemImage: "gauge.with.dots.needle.50percent") }
                RouteView().tabItem { Label("路线", systemImage: "map") }
            }
        } }
}

@MainActor
final class Model: ObservableObject {
    @Published var car: CarData?
    @Published var error: String?
    func load() async {
        do { car = try await CarAPI.fetch(); error = nil }
        catch { self.error = "获取失败，下拉重试" }
    }
}

struct ContentView: View {
    @StateObject var m = Model()
    let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let c = m.car {
                    socCard(c)
                    grid(c)
                    tyreCard(c)
                    batteryCard(c)
                    cellsCard(c)
                    Text("车况更新 \(c.update_time ?? "--")").font(.footnote).foregroundStyle(.secondary)
                } else {
                    ProgressView().padding(.top, 80)
                    Text(m.error ?? "加载中…").foregroundStyle(.secondary)
                }
            }.padding()
        }
        .background(Color(red: 0.96, green: 0.96, blue: 0.97))
        .refreshable { await m.load() }
        .task { await m.load() }
        .onReceive(timer) { _ in Task { await m.load() } }
    }

    func card<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        v().frame(maxWidth: .infinity, alignment: .leading)
            .padding(20).background(.white).cornerRadius(20)
            .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
    }
    func socCard(_ c: CarData) -> some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("当前电量").foregroundStyle(.secondary)
                    Spacer()
                    Text(c.charging == true ? "充电中 \(fmt(c.charge_power_kw)) kW" : "未充电")
                        .font(.subheadline).padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Color.gray.opacity(0.12)).cornerRadius(12)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Int(c.soc ?? 0))").font(.system(size: 72, weight: .bold))
                    Text("%").font(.title2).foregroundStyle(.secondary)
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("剩余续航").font(.footnote).foregroundStyle(.secondary)
                        Text("\(Int(c.range_km ?? 0)) km").font(.title2.bold())
                    }
                }
                ProgressView(value: (c.soc ?? 0) / 100).tint((c.soc ?? 0) < 20 ? .red : (c.soc ?? 0) < 30 ? .orange : .green)
            }
        }
    }
    func grid(_ c: CarData) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            stat("当前速度", "\(fmt(c.speed_kmh)) km/h")
            stat("总里程", "\(Int(c.odometer_km ?? 0)) km")
            stat("平均电耗", "\(fmt(c.avg_consumption)) kWh/100km")
            stat("电池温度", "\(fmt(c.battery_temp?.first))℃")
            stat("车内温度", "\(fmt(c.cabin_temp))℃")
            stat("哨兵模式", c.sentry == 1 ? "开" : "关")
        }
    }
    func stat(_ t: String, _ v: String) -> some View {
        card { VStack(alignment: .leading, spacing: 6) {
            Text(t).font(.footnote).foregroundStyle(.secondary)
            Text(v).font(.title3.bold())
        } }
    }
    func tyreCard(_ c: CarData) -> some View {
        card { VStack(alignment: .leading, spacing: 10) {
            Text("胎压 kPa").font(.headline)
            HStack {
                ForEach(Array(zip(["左前","右前","左后","右后"], c.tyre_kpa ?? [])), id: \.0) { n, v in
                    VStack { Text(n).font(.footnote).foregroundStyle(.secondary)
                        Text("\(Int(v))").font(.title3.bold()).foregroundStyle(v < 230 ? .orange : .primary) }
                    Spacer()
                }
            }
        } }
    }
    func batteryCard(_ c: CarData) -> some View {
        card { VStack(alignment: .leading, spacing: 8) {
            Text("电池健康").font(.headline)
            HStack {
                Text(c.battery_health ?? "--").font(.system(size: 40, weight: .bold)).foregroundStyle(.green)
                Spacer()
                VStack(alignment: .trailing) {
                    Text("电芯压差 \(fmt(c.cell_diff_mv)) mV")
                    Text("\(fmt3(c.cell_min))–\(fmt3(c.cell_max)) V").foregroundStyle(.secondary)
                }
            }
            if let a = c.battery_advice { Text(a).font(.footnote).foregroundStyle(.secondary) }
        } }
    }
    func cellsCard(_ c: CarData) -> some View {
        let cells = c.cell_voltages ?? []
        let mn = cells.min() ?? 0, mx = cells.max() ?? 0
        return card { VStack(alignment: .leading, spacing: 10) {
            Text("\(cells.count) 节电芯").font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach(Array(cells.enumerated()), id: \.offset) { i, v in
                    VStack(spacing: 2) {
                        Text("\(i + 1)").font(.caption2).foregroundStyle(.secondary)
                        Text(fmt3(v)).font(.caption.bold())
                    }.padding(6).frame(maxWidth: .infinity)
                    .background(v == mn ? Color.orange.opacity(0.2) : v == mx ? Color.green.opacity(0.2) : Color.gray.opacity(0.08))
                    .cornerRadius(8)
                }
            }
        } }
    }
    func fmt(_ v: Double?) -> String { v.map { String(format: "%.1f", $0) } ?? "--" }
    func fmt3(_ v: Double?) -> String { v.map { String(format: "%.3f", $0) } ?? "--" }
}
