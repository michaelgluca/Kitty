#if canImport(Security)
import Foundation
import SafetyDomain
import Security

/// Trusted contacts, in the Keychain, on this device only.
///
/// `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` is load-bearing rather than a
/// detail. Without `ThisDeviceOnly` the item is eligible for iCloud Keychain and
/// encrypted-backup migration, which would carry a user's list of who they would
/// turn to onto a device an abuser may control. See ADR-0004.
///
/// Compiled only where the Security framework exists, so the rest of the package
/// still builds and tests on Linux.
public struct KeychainContactStore: TrustedContactStoring {

    public enum Failure: Error, Equatable {
        case unexpectedStatus(OSStatus)
    }

    private let service: String
    private let account = "trusted-contacts"

    public init(service: String) {
        self.service = service
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    /// Reports why a stored list could not be read, as a `ContactStoreFailure`.
    ///
    /// A Keychain status other than success or "not found" says nothing about the
    /// data: the item may be intact and merely out of reach, as when the device is
    /// locked. That is reported as temporary, never as damage, so the screen does
    /// not offer to replace contacts that are still there.
    public func load() throws -> [TrustedContact] {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess else { throw ContactStoreFailure.temporarilyUnavailable }
        guard let data = item as? Data else { throw ContactStoreFailure.malformed }

        do {
            return try ContactEnvelope.decode(data)
        } catch let failure as ContactEnvelope.Failure {
            switch failure {
            case .futureSchema: throw ContactStoreFailure.newerVersion
            case .malformed: throw ContactStoreFailure.malformed
            }
        } catch {
            throw ContactStoreFailure.malformed
        }
    }

    public func save(_ contacts: [TrustedContact]) throws {
        let data = try ContactEnvelope.encode(contacts)

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]

        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess { return }

        guard updateStatus == errSecItemNotFound else {
            throw Failure.unexpectedStatus(updateStatus)
        }

        var insert = baseQuery
        insert.merge(attributes) { _, new in new }
        let addStatus = SecItemAdd(insert as CFDictionary, nil)
        guard addStatus == errSecSuccess else { throw Failure.unexpectedStatus(addStatus) }
    }
}
#endif
