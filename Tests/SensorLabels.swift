import XCTest
@testable import Sensors

final class SensorLabelTests: XCTestCase {
    private func label(_ name: String, type: SensorType = .temperature, language: String = "zh-Hans") -> String {
        let sensor = Sensor(key: "example", name: name, group: .sensor, type: type, platforms: [])
        return SensorLabel(sensor, language: language).title
    }

    func testNamesAndMeasurementTypes() {
        XCTAssertEqual(self.label("Airport"), "Airport（Wi-Fi 无线网络模块温度）")
        XCTAssertEqual(self.label("CPU performance core 12"), "CPU performance core 12（性能核心 12 温度）")
        XCTAssertEqual(self.label("Hottest CPU"), "Hottest CPU（CPU 最高温度）")
        XCTAssertEqual(self.label("12V rail", type: .voltage), "12V rail（12 V 供电轨电压）")
        XCTAssertEqual(self.label("DC In", type: .voltage), "DC In（直流输入电压）")
        XCTAssertEqual(self.label("DC In", type: .current), "DC In（直流输入电流）")
        XCTAssertEqual(self.label("DC In", type: .power), "DC In（直流输入功率）")
    }

    func testOtherLanguagesAndUnknownKeys() {
        XCTAssertEqual(self.label("Airport", language: "en"), "Airport")
        XCTAssertEqual(self.label("Airport", language: "zh-Hant"), "Airport")
        XCTAssertEqual(self.label("T???"), "T???")
        let unknown = Sensor(key: "TEST", name: "Airport", group: .unknown, type: .temperature, platforms: [])
        XCTAssertEqual(SensorLabel(unknown, language: "zh-Hans").title, "Airport")
    }

    func testKnownSensorNames() {
        for var sensor in SensorsList + HIDSensorsList {
            sensor.name = sensor.name.replacingOccurrences(of: "%", with: "12")
            XCTAssertNotNil(SensorLabel(sensor, language: "zh-Hans").annotation, sensor.name)
        }
    }
}
