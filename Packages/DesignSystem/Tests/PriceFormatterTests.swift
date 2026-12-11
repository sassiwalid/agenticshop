import Foundation
import Testing

@testable import DesignSystem

@Test func formatsAnAmountInTheGivenLocale() {
    let formatter = PriceFormatter(locale: Locale(identifier: "en_US"))
    #expect(formatter.string(amount: Decimal(string: "12.5")!, currencyCode: "USD") == "$12.50")
}

@Test func usesTheCurrencysOwnFractionDigits() {
    let formatter = PriceFormatter(locale: Locale(identifier: "en_US"))
    #expect(
        formatter.string(amount: Decimal(string: "1234.56")!, currencyCode: "USD") == "$1,234.56")
    #expect(formatter.string(amount: 1200, currencyCode: "JPY") == "¥1,200")
}
