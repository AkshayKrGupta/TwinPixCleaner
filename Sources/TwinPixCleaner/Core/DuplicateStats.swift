import Foundation

/// Aggregated counts and potential disk savings for a list of duplicate groups.
/// `duplicateCount` counts extra/removable copies only (e.g. a set of 3 identical photos has 2 duplicates).
public struct DuplicateStats: Equatable, Sendable {
    public let setCount: Int
    public let totalPhotos: Int
    public let duplicateCount: Int
    public let potentialSavings: Int64

    public init(groups: [DuplicateGroup]) {
        self.setCount = groups.count
        self.totalPhotos = groups.reduce(0) { $0 + $1.fileURLs.count }
        self.duplicateCount = groups.reduce(0) { $0 + max(0, $1.fileURLs.count - 1) }
        self.potentialSavings = groups.reduce(0) { total, group in
            total + Int64(max(0, group.fileURLs.count - 1)) * group.fileSize
        }
    }

    public var setsLabel: String {
        setCount == 1 ? "Duplicate Set" : "Duplicate Sets"
    }

    public var duplicatesLabel: String {
        duplicateCount == 1 ? "Duplicate Photo" : "Duplicate Photos"
    }
}
