//
//  SensorLabel.swift
//  Sensors
//

import Cocoa
import Kit

/// Presentation only. The original name, SMC key, history and remote payload stay unchanged.
struct SensorLabel {
    let original: String
    let annotation: String?

    var title: String {
        guard let annotation else { return self.original }
        return "\(self.original)（\(annotation)）"
    }

    // Keep the existing localized fallback in preferences outside Simplified Chinese.
    var preference: String {
        self.annotation == nil ? localizedString(self.original) : self.title
    }

    init(_ sensor: Sensor_p, language: String? = Bundle.main.preferredLocalizations.first) {
        guard language == "zh-Hans", sensor.group != .unknown else {
            self.original = sensor.name
            self.annotation = nil
            return
        }
        let name = sensor.type == .fan ? Self.fanName(sensor.name) : sensor.name
        let lookupName = name.hasPrefix("Fan #") ? name.replacingOccurrences(of: "Fan #", with: "Fan ") : name
        let key = "\(sensor.type.rawValue).\(lookupName)"
        let text = Self.translations[key] ?? Self.indexedTranslation(key)
        self.original = text == nil ? sensor.name : name
        self.annotation = text
    }

    private static let translations: [String: String] = {
        guard let url = Bundle.main.url(forResource: "SensorNames", withExtension: "strings",
                                        subdirectory: nil, localization: "zh-Hans"),
              let data = try? Data(contentsOf: url),
              let table = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String] else { return [:] }
        return table
    }()

    // Look up exact names first so the voltage in "12V rail" is never treated as an index.
    private static func indexedTranslation(_ key: String) -> String? {
        guard let range = key.range(of: "[0-9]+", options: .regularExpression) else { return nil }
        let template = key.replacingCharacters(in: range, with: "#")
        return self.translations[template]?.replacingOccurrences(of: "#", with: String(key[range]))
    }

    // The fan reader localizes these fallbacks before creating the sensor.
    private static func fanName(_ name: String) -> String {
        for key in ["Left fan", "Right fan"] where name == localizedString(key) { return key }
        let prefix = localizedString("Fan") + " #"
        if name.hasPrefix(prefix) { return "Fan #" + name.dropFirst(prefix.count) }
        return name
    }

    func needsTwoLines(width: CGFloat) -> Bool {
        guard self.annotation != nil else { return false }
        let font = NSFont.systemFont(ofSize: 12)
        return (self.title as NSString).size(withAttributes: [.font: font]).width > width
    }

    /// Narrow popups and history rows must reserve room for the live readings.
    func apply(to field: NSTextField, width: CGFloat, key: String) {
        let wrap = self.needsTwoLines(width: width)
        field.cell?.usesSingleLineMode = !wrap
        field.maximumNumberOfLines = wrap ? 2 : 1
        field.lineBreakMode = .byTruncatingTail
        field.stringValue = wrap ? self.original + "\n" + (self.annotation ?? "") : self.title
        field.toolTip = self.annotation == nil ? key : "\(self.title)\n\(key)"
        field.setAccessibilityLabel(self.title)
    }
}

extension Sensor_p {
    var displayLabel: SensorLabel { SensorLabel(self) }
}
