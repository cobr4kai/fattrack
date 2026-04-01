import Foundation
import SwiftData

struct EntryStore {
    let photoStorage: PhotoStorage

    @discardableResult
    func save(
        submission: AnalysisSubmission,
        response: AnalysisResponse,
        context: ModelContext
    ) throws -> StoredEntry {
        guard response.qualityPass else {
            throw EntryStoreError.failedQualityResult
        }

        let entryID = UUID()
        let frontPath: String
        let sidePath: String
        let backPath: String

        do {
            frontPath = try photoStorage.save(image: submission.frontImage, entryID: entryID, pose: .front)
            sidePath = try photoStorage.save(image: submission.sideImage, entryID: entryID, pose: .side)
            backPath = try photoStorage.save(image: submission.backImage, entryID: entryID, pose: .back)
        } catch {
            do {
                try photoStorage.removeEntryDirectory(entryID: entryID)
            } catch {
                throw EntryStoreError.photoCleanupFailed
            }
            throw error
        }

        let entry = StoredEntry(
            id: entryID,
            heightCm: submission.heightCm,
            weightKg: submission.weightKg,
            sexRawValue: submission.sex.rawValue,
            ageYears: submission.ageYears,
            waistCm: submission.waistCm,
            confidenceRawValue: response.confidence.rawValue,
            rangeLow: response.bodyFatRangeLow,
            rangeHigh: response.bodyFatRangeHigh,
            summaryText: response.summary,
            limitationsText: response.limitations,
            recaptureGuidanceText: response.recaptureGuidance,
            qualityPass: response.qualityPass,
            qualityIssues: response.qualityIssues,
            frontPhotoPath: frontPath,
            sidePhotoPath: sidePath,
            backPhotoPath: backPath
        )

        context.insert(entry)

        do {
            try context.save()
            return entry
        } catch {
            context.rollback()
            do {
                try photoStorage.removeEntryDirectory(entryID: entryID)
            } catch {
                throw EntryStoreError.photoCleanupFailed
            }
            throw error
        }
    }

    func delete(_ entry: StoredEntry, context: ModelContext) throws -> DeletionOutcome {
        let pendingDeletion = try photoStorage.prepareDelete(entryID: entry.id)
        let snapshot = StoredEntrySnapshot(entry: entry)
        context.delete(entry)

        do {
            try context.save()
        } catch {
            context.rollback()
            try pendingDeletion?.restore()
            throw error
        }

        guard let pendingDeletion else {
            return .completed
        }

        do {
            try pendingDeletion.commit()
            return .completed
        } catch {
            try pendingDeletion.restore()
            context.insert(snapshot.makeStoredEntry())
            do {
                try context.save()
            } catch {
                throw EntryStoreError.deleteRecoveryFailed
            }
            throw EntryStoreError.deleteFailedSafely
        }
    }

    func deleteAll(_ entries: [StoredEntry], context: ModelContext) throws -> DeletionOutcome {
        var preparedDeletions: [PreparedDeletion] = []

        do {
            for entry in entries {
                preparedDeletions.append(
                    PreparedDeletion(
                        snapshot: StoredEntrySnapshot(entry: entry),
                        pendingDeletion: try photoStorage.prepareDelete(entryID: entry.id)
                    )
                )
            }
        } catch {
            do {
                try restorePreparedDeletions(preparedDeletions)
            } catch {
                throw EntryStoreError.deleteRecoveryFailed
            }
            throw error
        }

        for entry in entries {
            context.delete(entry)
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            do {
                try restorePreparedDeletions(preparedDeletions)
            } catch {
                throw EntryStoreError.deleteRecoveryFailed
            }
            throw error
        }

        do {
            for preparedDeletion in preparedDeletions {
                try preparedDeletion.pendingDeletion?.commit()
            }
            return .completed
        } catch {
            let failedIndex = preparedDeletions.firstIndex { preparedDeletion in
                guard let pendingDeletion = preparedDeletion.pendingDeletion else {
                    return false
                }

                return pendingDeletion.fileManager.fileExists(atPath: pendingDeletion.trashURL.path)
            } ?? 0

            let remainingPreparedDeletions = preparedDeletions[failedIndex...]

            let restoredPreparedDeletions: ArraySlice<PreparedDeletion>
            do {
                restoredPreparedDeletions = try restorePreparedDeletions(remainingPreparedDeletions)
            } catch {
                throw EntryStoreError.deleteRecoveryFailed
            }

            for preparedDeletion in restoredPreparedDeletions {
                context.insert(preparedDeletion.snapshot.makeStoredEntry())
            }
            do {
                try context.save()
            } catch {
                throw EntryStoreError.deleteRecoveryFailed
            }

            throw EntryStoreError.partialDelete(count: failedIndex)
        }
    }

    private func restorePreparedDeletions(
        _ preparedDeletions: some BidirectionalCollection<PreparedDeletion>
    ) throws -> [PreparedDeletion] {
        for preparedDeletion in preparedDeletions.reversed() {
            try preparedDeletion.pendingDeletion?.restore()
        }

        return Array(preparedDeletions)
    }
}

enum EntryStoreError: LocalizedError {
    case failedQualityResult
    case photoCleanupFailed
    case deleteFailedSafely
    case deleteRecoveryFailed
    case partialDelete(count: Int)

    var errorDescription: String? {
        switch self {
        case .failedQualityResult:
            return "Retake your photos before saving. LeanCheck only saves successful estimates."
        case .photoCleanupFailed:
            return "LeanCheck couldn't safely clean up local photo files after a failed save. Please close the app and verify storage before trying again."
        case .deleteFailedSafely:
            return "LeanCheck kept this entry because it couldn't safely finish deleting the local photo files."
        case .deleteRecoveryFailed:
            return "LeanCheck couldn't restore this entry after a deletion problem. Please restart the app and verify your saved history before trying again."
        case let .partialDelete(count):
            return "LeanCheck removed \(count) entr\(count == 1 ? "y" : "ies") before stopping because it couldn't safely finish the remaining local photo cleanup."
        }
    }
}

enum DeletionOutcome {
    case completed
}

private struct PreparedDeletion {
    let snapshot: StoredEntrySnapshot
    let pendingDeletion: PendingEntryDeletion?
}

private struct StoredEntrySnapshot {
    let id: UUID
    let createdAt: Date
    let heightCm: Double
    let weightKg: Double
    let sexRawValue: String
    let ageYears: Int?
    let waistCm: Double?
    let confidenceRawValue: String
    let rangeLow: Double?
    let rangeHigh: Double?
    let summaryText: String
    let limitationsText: String
    let recaptureGuidanceText: String
    let qualityPass: Bool
    let qualityIssues: [String]
    let frontPhotoPath: String
    let sidePhotoPath: String
    let backPhotoPath: String

    init(entry: StoredEntry) {
        id = entry.id
        createdAt = entry.createdAt
        heightCm = entry.heightCm
        weightKg = entry.weightKg
        sexRawValue = entry.sexRawValue
        ageYears = entry.ageYears
        waistCm = entry.waistCm
        confidenceRawValue = entry.confidenceRawValue
        rangeLow = entry.rangeLow
        rangeHigh = entry.rangeHigh
        summaryText = entry.summaryText
        limitationsText = entry.limitationsText
        recaptureGuidanceText = entry.recaptureGuidanceText
        qualityPass = entry.qualityPass
        qualityIssues = entry.qualityIssues
        frontPhotoPath = entry.frontPhotoPath
        sidePhotoPath = entry.sidePhotoPath
        backPhotoPath = entry.backPhotoPath
    }

    func makeStoredEntry() -> StoredEntry {
        StoredEntry(
            id: id,
            createdAt: createdAt,
            heightCm: heightCm,
            weightKg: weightKg,
            sexRawValue: sexRawValue,
            ageYears: ageYears,
            waistCm: waistCm,
            confidenceRawValue: confidenceRawValue,
            rangeLow: rangeLow,
            rangeHigh: rangeHigh,
            summaryText: summaryText,
            limitationsText: limitationsText,
            recaptureGuidanceText: recaptureGuidanceText,
            qualityPass: qualityPass,
            qualityIssues: qualityIssues,
            frontPhotoPath: frontPhotoPath,
            sidePhotoPath: sidePhotoPath,
            backPhotoPath: backPhotoPath
        )
    }
}
