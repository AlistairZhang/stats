//
//  TemperatureColors.swift
//  Kit
//

import Cocoa

/// Limits are inclusive, in whole degrees Celsius, independent of the display unit.
struct TemperatureColors {
    static let defaults = TemperatureColors()
    private static let prefix = "Sensor_mini_temperature_"

    private(set) var lower = 60
    private(set) var upper = 80
    var cool: SColor = .green
    var warm: SColor = .orange
    var hot: SColor = .red

    init(lower: Int = 60, upper: Int = 80) {
        guard (0...149).contains(lower), (1...150).contains(upper), lower < upper else { return }
        self.lower = lower
        self.upper = upper
    }

    mutating func setLimits(lower: Int, upper: Int) {
        self.lower = min(max(0, lower), 149)
        self.upper = min(max(self.lower + 1, upper), 150)
    }

    func color(for celsius: Double?) -> NSColor? {
        guard let celsius, celsius.isFinite else { return nil }
        let degrees = celsius.rounded(.toNearestOrEven)
        if degrees <= Double(self.lower) { return self.cool.additional as? NSColor }
        if degrees <= Double(self.upper) { return self.warm.additional as? NSColor }
        return self.hot.additional as? NSColor
    }

    static func load() -> TemperatureColors {
        let store = Store.shared
        func color(_ name: String, _ fallback: SColor) -> SColor {
            let key = store.string(key: prefix + name, defaultValue: fallback.key)
            return SColor.fromString(key, defaultValue: fallback)
        }
        var palette = TemperatureColors(
            lower: store.int(key: prefix + "lower", defaultValue: defaults.lower),
            upper: store.int(key: prefix + "upper", defaultValue: defaults.upper)
        )
        palette.cool = color("cool", defaults.cool)
        palette.warm = color("warm", defaults.warm)
        palette.hot = color("hot", defaults.hot)
        return palette
    }

    func save() {
        let store = Store.shared
        store.set(key: Self.prefix + "lower", value: self.lower)
        store.set(key: Self.prefix + "upper", value: self.upper)
        store.set(key: Self.prefix + "cool", value: self.cool.key)
        store.set(key: Self.prefix + "warm", value: self.warm.key)
        store.set(key: Self.prefix + "hot", value: self.hot.key)
    }
}

final class TemperatureColorSettings: NSStackView {
    private var palette: TemperatureColors
    private let onChange: (TemperatureColors) -> Void
    private let lower = NSStepper()
    private let upper = NSStepper()
    private let ranges = [LabelField(), LabelField(), LabelField()]

    init(_ palette: TemperatureColors, onChange: @escaping (TemperatureColors) -> Void) {
        self.palette = palette
        self.onChange = onChange
        super.init(frame: .zero)
        self.orientation = .vertical
        self.rebuild()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func rebuild() {
        self.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let reset = self.buttonView(#selector(self.reset), text: localizedString("Reset"))
        reset.controlSize = .small
        let section = PreferencesSection(title: localizedString("Temperature") + " (°C)", accessory: reset)
        let choices = SColor.allColors.filter { $0 != .clear }
        let colors = [self.palette.cool, self.palette.warm, self.palette.hot]
        let actions = [#selector(self.changeCool), #selector(self.changeWarm), #selector(self.changeHot)]
        for i in colors.indices {
            let row = NSStackView()
            row.orientation = .horizontal
            row.alignment = .centerY
            row.spacing = 6
            self.ranges[i].textColor = .labelColor
            row.addArrangedSubview(self.ranges[i])
            if i < 2 {
                let stepper = i == 0 ? self.lower : self.upper
                stepper.valueWraps = false
                stepper.target = self
                stepper.action = #selector(self.changeLimits)
                stepper.controlSize = .small
                row.addArrangedSubview(stepper)
            }
            row.addArrangedSubview(NSView())
            row.addArrangedSubview(self.colorSelectView(action: actions[i], items: choices, selected: colors[i].key))
            section.add(row)
        }
        self.updateRanges()
        self.addArrangedSubview(section)
    }

    private func updateRanges() {
        let a = self.palette.lower
        let b = self.palette.upper
        self.lower.minValue = 0
        self.lower.maxValue = Double(b - 1)
        self.lower.integerValue = a
        self.upper.minValue = Double(a + 1)
        self.upper.maxValue = 150
        self.upper.integerValue = b
        self.ranges[0].stringValue = "≤ \(a) °C"
        self.ranges[1].stringValue = a + 1 == b ? "\(b) °C" : "\(a + 1)–\(b) °C"
        self.ranges[2].stringValue = "> \(b) °C"
        self.lower.setAccessibilityLabel(self.ranges[0].stringValue)
        self.upper.setAccessibilityLabel(self.ranges[1].stringValue)
    }

    private func commit() {
        self.palette.save()
        self.onChange(self.palette)
    }

    @objc private func changeLimits() {
        self.palette.setLimits(lower: self.lower.integerValue, upper: self.upper.integerValue)
        self.updateRanges()
        self.commit()
    }

    private func change(_ item: NSMenuItem, _ band: WritableKeyPath<TemperatureColors, SColor>) {
        guard let key = item.representedObject as? String else { return }
        self.palette[keyPath: band] = SColor.fromString(key)
        self.commit()
    }

    @objc private func changeCool(_ item: NSMenuItem) { self.change(item, \.cool) }
    @objc private func changeWarm(_ item: NSMenuItem) { self.change(item, \.warm) }
    @objc private func changeHot(_ item: NSMenuItem) { self.change(item, \.hot) }

    @objc private func reset() {
        self.palette = .defaults
        self.rebuild()
        self.commit()
    }
}
