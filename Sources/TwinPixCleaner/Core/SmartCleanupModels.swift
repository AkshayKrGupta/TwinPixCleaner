import Foundation

/// Top-level workflow selected during a scan.
public enum ScanKind: Equatable, Sendable {
    case duplicates
    case smartCleanup
}

/// Source library scanned by Smart Cleanup.
public enum SmartCleanupSource: Equatable, Sendable {
    case folder(URL)
    case photosLibrary
}

/// Smart Cleanup buckets derived from a single on-device Vision/metadata pass.
public enum CleanupBucket: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case screenshot
    case receiptDocument
    case handwrittenNote
    case idPhoto
    case blurry
    case largeFile

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .screenshot: return "Screenshots"
        case .receiptDocument: return "Receipts & Docs"
        case .handwrittenNote: return "Handwritten Notes"
        case .idPhoto: return "ID Photos"
        case .blurry: return "Blurry & Low Quality"
        case .largeFile: return "Large Files"
        }
    }

    public var shortLabel: String {
        switch self {
        case .screenshot: return "Screenshot"
        case .receiptDocument: return "Receipt/Doc"
        case .handwrittenNote: return "Note"
        case .idPhoto: return "ID Photo"
        case .blurry: return "Blurry"
        case .largeFile: return "Large"
        }
    }

    public var icon: String {
        switch self {
        case .screenshot: return "camera.viewfinder"
        case .receiptDocument: return "doc.text.viewfinder"
        case .handwrittenNote: return "pencil.and.outline"
        case .idPhoto: return "person.text.rectangle"
        case .blurry: return "drop.triangle"
        case .largeFile: return "externaldrive.badge.exclamationmark"
        }
    }
}

/// Distinguishes ID card/document photos from passport-style headshots under `.idPhoto`.
public enum IDPhotoSubtype: String, Codable, Hashable, Sendable {
    case idCard
    case passportHeadshot

    public var displayLabel: String {
        switch self {
        case .idCard: return "ID Card"
        case .passportHeadshot: return "Headshot"
        }
    }
}

/// Fast, reliable people filters based on Vision face detection and headshot geometry.
public enum PeopleFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case hasPeople = "Has People"
    case solo = "Solo"
    case group = "Group (2+)"
    case headshot = "Headshots"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .all: return "photo"
        case .hasPeople: return "person.fill"
        case .solo: return "person.crop.square"
        case .group: return "person.2.fill"
        case .headshot: return "person.crop.rectangle"
        }
    }

    public func matches(faceSummary: FaceSummary) -> Bool {
        switch self {
        case .all: return true
        case .hasPeople: return faceSummary.faceCount >= 1
        case .solo: return faceSummary.faceCount == 1
        case .group: return faceSummary.faceCount >= 2
        case .headshot: return faceSummary.isPassportHeadshot
        }
    }
}

/// A matched Smart Cleanup bucket for a single photo.
/// Stores only category tag, confidence, optional subtype, and abstract signal names — never raw OCR text.
public struct BucketMatch: Codable, Equatable, Hashable, Sendable {
    public let bucket: CleanupBucket
    public let confidence: Float
    public let subtype: IDPhotoSubtype?
    public let signals: [String]

    public init(
        bucket: CleanupBucket,
        confidence: Float,
        subtype: IDPhotoSubtype? = nil,
        signals: [String] = []
    ) {
        self.bucket = bucket
        self.confidence = confidence
        self.subtype = subtype
        self.signals = signals
    }
}

/// Indexed metadata for a single photo analyzed by Smart Cleanup.
public struct IndexedPhoto: Identifiable, Equatable, Sendable {
    public var id: URL { url }
    public let url: URL
    public let fileSize: Int64
    public let creationDate: Date?
    public let sharpnessScore: Float
    public let faceSummary: FaceSummary
    public let matches: [BucketMatch]

    public init(
        url: URL,
        fileSize: Int64,
        creationDate: Date?,
        sharpnessScore: Float,
        faceSummary: FaceSummary,
        matches: [BucketMatch]
    ) {
        self.url = url
        self.fileSize = fileSize
        self.creationDate = creationDate
        self.sharpnessScore = sharpnessScore
        self.faceSummary = faceSummary
        self.matches = matches
    }

    public var buckets: Set<CleanupBucket> {
        Set(matches.map(\.bucket))
    }

    public func matches(bucket: CleanupBucket) -> Bool {
        matches.contains(where: { $0.bucket == bucket })
    }

    public var idPhotoSubtype: IDPhotoSubtype? {
        matches.first(where: { $0.bucket == .idPhoto })?.subtype
    }
}

/// Result returned by `SmartLibraryScanner`.
public struct SmartCleanupIndex: Equatable, Sendable {
    public let photos: [IndexedPhoto]
    public let skippedSummary: SkippedSummary
    public let source: SmartCleanupSource

    public init(photos: [IndexedPhoto], skippedSummary: SkippedSummary, source: SmartCleanupSource) {
        self.photos = photos
        self.skippedSummary = skippedSummary
        self.source = source
    }
}
