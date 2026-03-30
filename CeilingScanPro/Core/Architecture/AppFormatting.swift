import Foundation

enum AppFormatting {
    static func area(_ value: Double) -> String {
        "\(number(value)) m2"
    }

    static func length(_ value: Double) -> String {
        "\(number(value)) m"
    }

    static func height(_ value: Double) -> String {
        "\(number(value)) m"
    }

    static func currency(_ value: Double) -> String {
        value.formatted(.currency(code: "RUB").precision(.fractionLength(0)))
    }

    static func timestamp(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    private static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }
}
