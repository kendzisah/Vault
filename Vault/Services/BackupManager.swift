import Foundation
import SwiftData
import CryptoKit
import UniformTypeIdentifiers

// §10 — encrypted backup IO. Format:
//   [12-byte nonce][ciphertext][16-byte AES-GCM tag]
// Plaintext is JSON-encoded VaultBackup.

enum BackupError: Error, LocalizedError {
    case keyMissing
    case keychainWriteFailed(OSStatus)
    case decryptionFailed
    case invalidFile
    case writeFailed(Error)

    var errorDescription: String? {
        switch self {
        case .keyMissing:                  return "Couldn't find the encryption key."
        case let .keychainWriteFailed(s):  return "Couldn't store the encryption key (status \(s))."
        case .decryptionFailed:
            return "This backup was made on a different device and can't be opened here. Vault uses on-device encryption keys."
        case .invalidFile:                 return "That file isn't a Vault backup."
        case let .writeFailed(error):      return error.localizedDescription
        }
    }
}

struct VaultBackup: Codable {
    let version: Int
    let exportedAt: Date
    let envelopes: [EnvelopeBackup]
    let transactions: [TransactionBackup]
    let budgetMonths: [BudgetMonthBackup]
    let settings: SettingsBackup

    static let currentVersion = 1
}

struct EnvelopeBackup: Codable {
    let id: UUID
    let name: String
    let budgetedAmount: Double
    let colorHex: String
    let icon: String
    let sortOrder: Int
    let isArchived: Bool
    let createdAt: Date
    // Optional so v1 backup files (which predate cycles) decode cleanly.
    let resetCycle: String?
    let cycleAnchor: Date?
}

struct TransactionBackup: Codable {
    let id: UUID
    let amount: Double
    let note: String
    let date: Date
    let isIncome: Bool
    let envelopeId: UUID?
    let createdAt: Date
}

struct BudgetMonthBackup: Codable {
    let year: Int
    let month: Int
    let monthlyIncome: Double
    let createdAt: Date
}

struct SettingsBackup: Codable {
    let currencyCode: String
    // §10.1 — settings.isPurchased intentionally NOT included; entitlement
    // is restored via StoreKit, not the backup file.
}

@MainActor
enum BackupManager {

    static let fileExtension = "vaultbackup"

    static var contentTypes: [UTType] {
        if let custom = UTType(filenameExtension: fileExtension) {
            return [custom, .data]
        }
        return [.data]
    }

    // MARK: - Export

    static func export(context: ModelContext, settings: AppSettings) throws -> URL {
        let backup = try snapshot(from: context, settings: settings)
        let plaintext = try JSONEncoder.iso8601.encode(backup)
        let key = try KeychainStore.loadOrCreateSymmetricKey()
        let nonce = AES.GCM.Nonce()
        let sealed = try AES.GCM.seal(plaintext, using: key, nonce: nonce)
        guard let combined = sealed.combined else {
            throw BackupError.invalidFile
        }
        // sealed.combined is already [nonce][ciphertext][tag] in that exact byte
        // layout per CryptoKit docs — match the §10.1 spec.
        let url = URL.temporaryDirectory.appending(path: filename(for: .now))
        do {
            try combined.write(to: url, options: .atomic)
        } catch {
            throw BackupError.writeFailed(error)
        }
        return url
    }

    private static func snapshot(from context: ModelContext, settings: AppSettings) throws -> VaultBackup {
        let envelopes = try context.fetch(FetchDescriptor<Envelope>(sortBy: [SortDescriptor(\.sortOrder)]))
        let transactions = try context.fetch(FetchDescriptor<Transaction>(sortBy: [SortDescriptor(\.date)]))
        let months = try context.fetch(FetchDescriptor<BudgetMonth>(sortBy: [SortDescriptor(\.year), SortDescriptor(\.month)]))

        return VaultBackup(
            version: VaultBackup.currentVersion,
            exportedAt: .now,
            envelopes: envelopes.map { env in
                EnvelopeBackup(
                    id: env.id,
                    name: env.name,
                    budgetedAmount: env.budgetedAmount,
                    colorHex: env.colorHex,
                    icon: env.icon,
                    sortOrder: env.sortOrder,
                    isArchived: env.isArchived,
                    createdAt: env.createdAt,
                    resetCycle: env.resetCycle,
                    cycleAnchor: env.cycleAnchor
                )
            },
            transactions: transactions.map { tx in
                TransactionBackup(
                    id: tx.id,
                    amount: tx.amount,
                    note: tx.note,
                    date: tx.date,
                    isIncome: tx.isIncome,
                    envelopeId: tx.envelope?.id,
                    createdAt: tx.createdAt
                )
            },
            budgetMonths: months.map { m in
                BudgetMonthBackup(
                    year: m.year,
                    month: m.month,
                    monthlyIncome: m.monthlyIncome,
                    createdAt: m.createdAt
                )
            },
            settings: SettingsBackup(currencyCode: settings.currencyCode)
        )
    }

    private static func filename(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd-HHmmss"
        f.locale = Locale(identifier: "en_US_POSIX")
        return "Vault-\(f.string(from: date)).\(fileExtension)"
    }

    // MARK: - Import

    static func import_(url: URL, context: ModelContext, settings: AppSettings) throws {
        let needsScope = url.startAccessingSecurityScopedResource()
        defer { if needsScope { url.stopAccessingSecurityScopedResource() } }

        let combined = try Data(contentsOf: url)
        let key = try KeychainStore.loadOrCreateSymmetricKey()
        let plaintext: Data
        do {
            let box = try AES.GCM.SealedBox(combined: combined)
            plaintext = try AES.GCM.open(box, using: key)
        } catch {
            throw BackupError.decryptionFailed
        }
        let backup: VaultBackup
        do {
            backup = try JSONDecoder.iso8601.decode(VaultBackup.self, from: plaintext)
        } catch {
            throw BackupError.invalidFile
        }
        try replace(with: backup, context: context, settings: settings)
    }

    private static func replace(with backup: VaultBackup, context: ModelContext, settings: AppSettings) throws {
        // Wipe existing.
        try delete(allOf: Envelope.self, in: context)
        try delete(allOf: Transaction.self, in: context)
        try delete(allOf: BudgetMonth.self, in: context)

        // Re-insert envelopes first so transaction relationships can resolve.
        var envelopesByID: [UUID: Envelope] = [:]
        for backupEnv in backup.envelopes {
            let cycle = backupEnv.resetCycle
                .flatMap { BudgetCycle(rawValue: $0) } ?? .monthly
            let envelope = Envelope(
                id: backupEnv.id,
                name: backupEnv.name,
                budgetedAmount: backupEnv.budgetedAmount,
                colorHex: backupEnv.colorHex,
                icon: backupEnv.icon,
                sortOrder: backupEnv.sortOrder,
                isArchived: backupEnv.isArchived,
                createdAt: backupEnv.createdAt,
                resetCycle: cycle,
                cycleAnchor: backupEnv.cycleAnchor
            )
            context.insert(envelope)
            envelopesByID[backupEnv.id] = envelope
        }

        for backupTx in backup.transactions {
            let envelope: Envelope? = backupTx.envelopeId.flatMap { envelopesByID[$0] }
            let tx = Transaction(
                id: backupTx.id,
                amount: backupTx.amount,
                note: backupTx.note,
                date: backupTx.date,
                isIncome: backupTx.isIncome,
                envelope: envelope,
                createdAt: backupTx.createdAt
            )
            context.insert(tx)
        }

        for backupMonth in backup.budgetMonths {
            let month = BudgetMonth(
                year: backupMonth.year,
                month: backupMonth.month,
                monthlyIncome: backupMonth.monthlyIncome,
                createdAt: backupMonth.createdAt
            )
            context.insert(month)
        }

        settings.currencyCode = backup.settings.currencyCode
        WidgetSnapshotWriter.write(context: context, settings: settings)
    }

    private static func delete<M: PersistentModel>(allOf type: M.Type, in context: ModelContext) throws {
        let items = try context.fetch(FetchDescriptor<M>())
        for item in items { context.delete(item) }
    }
}

// MARK: - JSON helpers

extension JSONEncoder {
    static var iso8601: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }
}

extension JSONDecoder {
    static var iso8601: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
