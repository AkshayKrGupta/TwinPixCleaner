import Foundation

/// Shared age filter options used across Duplicate Results and Smart Cleanup.
public enum AgeFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "Any Date"
    case olderThan3Months = "Older than 3m"
    case olderThan6Months = "Older than 6m"
    case olderThan1Year = "Older than 1y"
    case olderThan2Years = "Older than 2y"

    public var id: String { rawValue }

    /// Computes the cutoff date relative to `referenceDate`. Returns `nil` for `.all`.
    public func cutoffDate(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> Date? {
        switch self {
        case .all:
            return nil
        case .olderThan3Months:
            return calendar.date(byAdding: .month, value: -3, to: referenceDate)
        case .olderThan6Months:
            return calendar.date(byAdding: .month, value: -6, to: referenceDate)
        case .olderThan1Year:
            return calendar.date(byAdding: .year, value: -1, to: referenceDate)
        case .olderThan2Years:
            return calendar.date(byAdding: .year, value: -2, to: referenceDate)
        }
    }

    public func matches(creationDate: Date?, referenceDate: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard let cutoff = cutoffDate(relativeTo: referenceDate, calendar: calendar) else {
            return true
        }
        guard let creationDate else {
            return false
        }
        return creationDate <= cutoff
    }
}

/// Shared minimum file size filter options (decimal MB matching macOS Finder / `countStyle: .file`).
public enum MinSizeFilter: String, CaseIterable, Identifiable, Sendable {
    case any = "Any Size"
    case atLeast1MB = "≥ 1 MB"
    case atLeast5MB = "≥ 5 MB"
    case atLeast10MB = "≥ 10 MB"
    case atLeast25MB = "≥ 25 MB"

    public var id: String { rawValue }

    public var minimumBytes: Int64 {
        switch self {
        case .any: return 0
        case .atLeast1MB: return 1_000_000
        case .atLeast5MB: return 5_000_000
        case .atLeast10MB: return 10_000_000
        case .atLeast25MB: return 25_000_000
        }
    }

    public func matches(fileSize: Int64) -> Bool {
        fileSize >= minimumBytes
    }
}

/// Reusable date and size filter criteria shared across Duplicate Results and Smart Cleanup.
public struct PhotoFilterCriteria: Equatable, Sendable {
    public var age: AgeFilter
    public var minSize: MinSizeFilter

    public init(age: AgeFilter = .all, minSize: MinSizeFilter = .any) {
        self.age = age
        self.minSize = minSize
    }

    public var isActive: Bool {
        age != .all || minSize != .any
    }

    public mutating func reset() {
        age = .all
        minSize = .any
    }

    public func matches(
        fileSize: Int64,
        creationDate: Date?,
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        guard minSize.matches(fileSize: fileSize) else { return false }
        return age.matches(creationDate: creationDate, referenceDate: referenceDate, calendar: calendar)
    }
}
