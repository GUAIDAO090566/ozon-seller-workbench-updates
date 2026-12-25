
import SwiftUI

struct Station: Identifiable {
    let id: Int; let city: String; let name: String; let km: Int
    let arriveSOC: Double; let targetSOC: Int; let power: String; let price: Double; let eta: String; let note: String
}
let stations: [Station] = [
 .init(id:0,city:"衢州",name:"特来电衢江区高速东出口停车场充电站",km:282,arriveSOC:21.7,targetSOC:95,power:"120 kW",price:1.00,eta:"1月5日 10:19",note:"距衢州东收费站203米 · 24h"),
 .init(id:1,city:"鹰潭",name:"云快充鹰潭东高速路口站",km:251,arriveSOC:25.3,targetSOC:90,power:"240 kW",price:0.85,eta:"1月5日 15:52",note:"G320国道段 · 24h · 停车免费"),
 .init(id:2,city:"南昌外围",name:"星星充电南昌向塘星塘湾",km:133,arriveSOC:53.1,targetSOC:95,power:"360 kW",price:0.91,eta:"1月5日 18:26",note:"向塘 · 24h"),
 .init(id:3,city:"宜春",name:"中国石化湖田中学充电站宜春",km:208,arriveSOC:37.2,targetSOC:90,power:"120 kW",price:1.23,eta:"1月5日 21:53",note:"近高速出入口 · 24h"),
 .init(id:4,city:"湘潭",name:"中国石化月亮山重卡充电站湘潭",km:195,arriveSOC:35.8,targetSOC:95,power:"250 kW",price:1.18,eta:"1月6日 01:11",note:"距竹埠港收费站约300米 · 24h"),
 .init(id:5,city:"邵阳",name:"中国铁塔南山美郡充电站邵阳",km:186,arriveSOC:43.3,targetSOC:90,power:"120 kW",price:1.01,eta:"1月6日 04:22",note:"距邵阳南收费站967米 · 24h"),
 .init(id:6,city:"怀化",name:"特来电鹤城区人大停车场充电站怀化",km:212,arriveSOC:31.1,targetSOC:95,power:"480–600 kW",price:0.89,eta:"1月6日 07:52",note:"液冷超充 · 24h · 停车免费"),
 .init(id:7,city:"凯里",name:"新电途凯里南站重卡充电站",km:276,arriveSOC:18.3,targetSOC:90,power:"320 kW",price:0.92,eta:"1月6日 12:06",note:"到站电量偏低 · 怀化务必充到95% · 三穗备用"),
 .init(id:8,city:"贵阳外围",name:"南方电网贵阳泉湖公园充电站",km:154,arriveSOC:47.2,targetSOC:95,power:"600 kW",price:0.81,eta:"1月6日 14:55",note:"白云收费站3.4km · 24h"),
]

struct RouteView: View {
    @AppStorage("departureTS") var departureTS: Double = 0
    @AppStorage("costsJSON") var costsJSON: String = "{}"
    @State var now = Date()
    @State var carSOC: Double?
    let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var costs: [String:String] { (try? JSONDecoder().decode([String:String].self, from: Data(costsJSON.utf8))) ?? [:] }
    var totalCost: Double { costs.values.compactMap(Double.init).reduce(0,+) }
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                ForEach(stations) { s in stationCard(s) }
                destinationCard
                Text("360km冬季规划 · 白天G320 · 其余高速 · 下高速充电 · 价格为核实当时价，出发前复核")
                    .font(.footnote).foregroundStyle(.secondary)
            }.padding()
        }
        .background(Color(red:0.96,green:0.96,blue:0.97))
        .onReceive(tick) { now = $0 }
        .task { carSOC = (try? await CarAPI.fetch())?.soc }
    }
    var header: some View {
        VStack(alignment:.leading, spacing:10) {
            Text("温州 → 普安").font(.system(size:34,weight:.bold))
            Text("2027年1月5日 07:00 出发 · 两人轮换 · 不住宿 · 约2,050 km · 预计1月6日19:04到达")
                .font(.subheadline).foregroundStyle(.secondary)
            if let soc = carSOC { Text("车辆当前电量 \(Int(soc))%").font(.headline) }
            if departureTS == 0 {
                Button("已经出发，开始计时") { departureTS = Date().timeIntervalSince1970 }
                    .buttonStyle(.borderedProminent).controlSize(.large)
            } else {
                let el = Int(now.timeIntervalSince1970 - departureTS)
                Text("已出发 \(el/3600)小时\((el%3600)/60)分\(el%60)秒").font(.title3.bold())
                Button("重置计时") { departureTS = 0 }.font(.footnote)
            }
            Text("已花费 ¥\(String(format:"%.0f",totalCost))（充电+高速，手动填写）").font(.headline)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(20).background(.white).cornerRadius(20)
    }
    func stationCard(_ s: Station) -> some View {
        VStack(alignment:.leading, spacing:8) {
            HStack { Text("⚡ \(s.city)").font(.title3.bold()); Spacer(); Text("¥\(String(format:"%.2f",s.price))/度").foregroundStyle(.orange).bold() }
            Text(s.name).font(.subheadline)
            Text("本段 \(s.km) km · 预计 \(s.eta) 到达 · 到站 \(String(format:"%.1f",s.arriveSOC))% → 充到 \(s.targetSOC)% · \(s.power)")
                .font(.footnote).foregroundStyle(.secondary)
            ProgressView(value: s.arriveSOC/100).tint(s.arriveSOC < 20 ? .red : .blue)
            Text(s.note).font(.footnote).foregroundStyle(.secondary)
            HStack {
                Button("高德导航") { openNav(s.name) }.buttonStyle(.borderedProminent)
                TextField("实际花费 ¥", text: Binding(
                    get: { costs[String(s.id)] ?? "" },
                    set: { v in var c = costs; c[String(s.id)] = v
                        costsJSON = String(data: (try? JSONEncoder().encode(c)) ?? Data(), encoding:.utf8) ?? "{}" }))
                    .keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
            }
        }.frame(maxWidth:.infinity,alignment:.leading).padding(20).background(.white).cornerRadius(20)
    }
    var destinationCard: some View {
        VStack(alignment:.leading, spacing:8) {
            Text("🏁 普安纳茶小区").font(.title3.bold())
            Text("最后一段 252 km · 预计到站 25.0% · 1月6日约19:04（睡2小时约21:00）")
                .font(.footnote).foregroundStyle(.secondary)
            Button("高德导航") { openNav("普安县江西坡镇纳茶小区") }.buttonStyle(.borderedProminent)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(20).background(.white).cornerRadius(20)
    }
    func openNav(_ keyword: String) {
        let q = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        if let u = URL(string: "https://uri.amap.com/search?keyword=\(q)&src=mypage") {
            UIApplication.shared.open(u)
        }
    }
}
