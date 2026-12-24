import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("PhotoFilterCriteria Tests")
struct PhotoFilterCriteriaTests {

    private var fixedReference: Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 23
        components.timeZone = TimeZone(secondsFromGMT: 0)
        return Calendar(identifier: .gregorian).date(from: components)!
    }

    private var gregorianUTC: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    @Test("Default criteria is inactive and matches everything")
    func testDefaultInactiveMatchesAll() {
        let criteria = PhotoFilterCriteria()
        #expect(!criteria.isActive)
        #expect(criteria.matches(fileSize: 0, creationDate: nil, referenceDate: fixedReference, calendar: gregorianUTC))
        #expect(criteria.matches(fileSize: 500, creationDate: fixedReference, referenceDate: fixedReference, calendar: gregorianUTC))
    }

    @Test("Minimum size thresholds match exact boundaries using decimal MB")
    func testMinSizeBoundaries() {
        #expect(MinSizeFilter.atLeast1MB.matches(fileSize: 1_000_000))
        #expect(!MinSizeFilter.atLeast1MB.matches(fileSize: 999_999))
        #expect(MinSizeFilter.atLeast5MB.matches(fileSize: 5_000_000))
        #expect(!MinSizeFilter.atLeast5MB.matches(fileSize: 4_999_999))
        #expect(MinSizeFilter.atLeast10MB.matches(fileSize: 10_000_000))
        #expect(MinSizeFilter.atLeast25MB.matches(fileSize: 25_000_000))
        #expect(!MinSizeFilter.atLeast25MB.matches(fileSize: 24_999_999))
    }

    @Test("Age filters compare against reference date and reject nil dates when active")
    func testAgeFilters() {
        let fourMonthsAgo = gregorianUTC.date(byAdding: .month, value: -4, to: fixedReference)!
        let twoMonthsAgo = gregorianUTC.date(byAdding: .month, value: -2, to: fixedReference)!
        let thirteenMonthsAgo = gregorianUTC.date(byAdding: .month, value: -13, to: fixedReference)!

        #expect(AgeFilter.olderThan3Months.matches(creationDate: fourMonthsAgo, referenceDate: fixedReference, calendar: gregorianUTC))
        #expect(!AgeFilter.olderThan3Months.matches(creationDate: twoMonthsAgo, referenceDate: fixedReference, calendar: gregorianUTC))
        #expect(!AgeFilter.olderThan3Months.matches(creationDate: nil, referenceDate: fixedReference, calendar: gregorianUTC))

        #expect(AgeFilter.olderThan1Year.matches(creationDate: thirteenMonthsAgo, referenceDate: fixedReference, calendar: gregorianUTC))
        #expect(!AgeFilter.olderThan1Year.matches(creationDate: fourMonthsAgo, referenceDate: fixedReference, calendar: gregorianUTC))
    }

    @Test("Combined criteria applies AND logic and reset clears both filters")
    func testCombinedAndReset() {
        var criteria = PhotoFilterCriteria(age: .olderThan6Months, minSize: .atLeast5MB)
        let oldDate = gregorianUTC.date(byAdding: .year, value: -1, to: fixedReference)!
        let recentDate = gregorianUTC.date(byAdding: .month, value: -1, to: fixedReference)!

        #expect(criteria.isActive)
        #expect(criteria.matches(fileSize: 6_000_000, creationDate: oldDate, referenceDate: fixedReference, calendar: gregorianUTC))
        #expect(!criteria.matches(fileSize: 2_000_000, creationDate: oldDate, referenceDate: fixedReference, calendar: gregorianUTC))
        #expect(!criteria.matches(fileSize: 6_000_000, creationDate: recentDate, referenceDate: fixedReference, calendar: gregorianUTC))

        criteria.reset()
        #expect(!criteria.isActive)
        #expect(criteria.age == .all)
        #expect(criteria.minSize == .any)
    }
}
