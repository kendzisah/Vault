import XCTest
import SwiftData
import CryptoKit
@testable import Vault

// §10 — round-trip equality for the encrypted backup. The Keychain isn't
// available in unit tests, so we stub the key path by exercising the JSON
// codec directly and AES.GCM with a known key.
final class BackupRoundTripTests: XCTestCase {

    func test_jsonRoundTrip_smallPayload() throws {
        let backup = sampleBackup(envelopes: 1, transactions: 2, months: 1)
        let data = try JSONEncoder.iso8601.encode(backup)
        let decoded = try JSONDecoder.iso8601.decode(VaultBackup.self, from: data)
        XCTAssertEqual(decoded.envelopes.count, 1)
        XCTAssertEqual(decoded.transactions.count, 2)
        XCTAssertEqual(decoded.budgetMonths.count, 1)
        XCTAssertEqual(decoded.settings.currencyCode, "USD")
    }

    func test_jsonRoundTrip_largePayload() throws {
        let backup = sampleBackup(envelopes: 30, transactions: 3000, months: 12)
        let data = try JSONEncoder.iso8601.encode(backup)
        let decoded = try JSONDecoder.iso8601.decode(VaultBackup.self, from: data)
        XCTAssertEqual(decoded.transactions.count, 3000)
        XCTAssertEqual(decoded.envelopes.count, 30)
    }

    func test_aesGcm_roundTrip() throws {
        let key = SymmetricKey(size: .bits256)
        let plaintext = "Vault on-device backup payload".data(using: .utf8)!
        let sealed = try AES.GCM.seal(plaintext, using: key, nonce: AES.GCM.Nonce())
        let combined = try XCTUnwrap(sealed.combined)

        // Layout: [12 nonce][ciphertext][16 tag]. Verify total length.
        XCTAssertEqual(combined.count, 12 + plaintext.count + 16)

        let box = try AES.GCM.SealedBox(combined: combined)
        let decoded = try AES.GCM.open(box, using: key)
        XCTAssertEqual(decoded, plaintext)
    }

    func test_aesGcm_wrongKey_failsAsCrossDeviceWould() throws {
        let key = SymmetricKey(size: .bits256)
        let other = SymmetricKey(size: .bits256)
        let sealed = try AES.GCM.seal("data".data(using: .utf8)!, using: key, nonce: AES.GCM.Nonce())
        let box = try AES.GCM.SealedBox(combined: XCTUnwrap(sealed.combined))
        XCTAssertThrowsError(try AES.GCM.open(box, using: other))
    }

    // MARK: - Helpers

    private func sampleBackup(envelopes: Int, transactions: Int, months: Int) -> VaultBackup {
        let envs = (0..<envelopes).map { i in
            EnvelopeBackup(
                id: UUID(), name: "Envelope \(i)", budgetedAmount: Double(100 * (i + 1)),
                colorHex: "#2563EB", icon: "tray.fill", sortOrder: i,
                isArchived: false, createdAt: .now
            )
        }
        let envIDs = envs.map { $0.id }
        let txs = (0..<transactions).map { i -> TransactionBackup in
            let envelopeId: UUID? = i % 5 == 0 ? nil : envIDs[i % envIDs.count]
            return TransactionBackup(
                id: UUID(), amount: Double(i % 100) + 0.50,
                note: "Tx \(i)", date: .now.addingTimeInterval(Double(-i * 60)),
                isIncome: envelopeId == nil, envelopeId: envelopeId,
                createdAt: .now
            )
        }
        let mons = (0..<months).map { i in
            BudgetMonthBackup(year: 2026, month: ((i % 12) + 1),
                              monthlyIncome: 5000, createdAt: .now)
        }
        return VaultBackup(
            version: VaultBackup.currentVersion,
            exportedAt: .now,
            envelopes: envs,
            transactions: txs,
            budgetMonths: mons,
            settings: SettingsBackup(currencyCode: "USD")
        )
    }
}
