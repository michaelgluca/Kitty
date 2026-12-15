import Foundation
import Observation
import SafetyDomain
import SafetyServices
import SwiftUI

/// The trusted-contact list, as the screens see it.
///
/// Every change is saved before it is shown. If the save fails, the list on screen
/// stays as it was and the failure is reported, so the screen never shows a contact
/// who will be gone at the next launch.
@MainActor
@Observable
public final class ContactsModel {

    public enum LoadState: Equatable, Sendable {
        case notLoaded
        case loaded
        /// The stored list exists but cannot be read. `unreadableReason` says why.
        /// Editing is refused, so nothing silently overwrites contacts that may
        /// still be recoverable.
        case unreadable
    }

    /// Why the list is unreadable. Each has a different way forward, and only one
    /// of them is to replace the list.
    public enum UnreadableReason: Equatable, Sendable {
        /// The stored data is damaged. Nothing will bring it back, so the person
        /// may start a new list.
        case damaged
        /// Saved by a newer version of the app. Updating brings it back, so
        /// replacing it is never offered.
        case newerVersion
        /// The device would not hand the list over just now, for example because
        /// it was locked. The list is probably intact, so it is read again rather
        /// than replaced.
        case temporary
    }

    public enum Problem: Equatable, Sendable {
        case rejected(TrustedContactRejection, number: String)
        case saveFailed
        case pickerUnavailable
        /// The list already holds `maximumContacts` people.
        case listFull
    }

    /// The most people an alert goes to. One message to a long list is slower to
    /// review and send, and some carriers refuse large group texts outright.
    nonisolated public static let maximumContacts = 10

    public private(set) var contacts: [TrustedContact] = []
    public private(set) var loadState: LoadState = .notLoaded
    /// Set exactly while `loadState` is `.unreadable`.
    public private(set) var unreadableReason: UnreadableReason?
    public var problem: Problem?

    public var canEdit: Bool { loadState == .loaded }

    private let store: any TrustedContactStoring
    private let picker: any ContactPicking

    public init(store: any TrustedContactStoring, picker: any ContactPicking) {
        self.store = store
        self.picker = picker
    }

    public func load() {
        do {
            contacts = try store.load()
            loadState = .loaded
            unreadableReason = nil
        } catch let failure as ContactStoreFailure {
            contacts = []
            loadState = .unreadable
            switch failure {
            case .malformed: unreadableReason = .damaged
            case .newerVersion: unreadableReason = .newerVersion
            case .temporarilyUnavailable: unreadableReason = .temporary
            }
        } catch {
            // An error the store did not classify says nothing about the data, so
            // it gets the one answer that never invites replacing the list.
            contacts = []
            loadState = .unreadable
            unreadableReason = .temporary
        }
    }

    /// Reads the list again if the last attempt failed for a reason that may have
    /// passed. Called when the app becomes active, before an alert is raised, and
    /// from the screen's Try again button. Does nothing in any other state, so a
    /// readable list is never reloaded under an edit.
    public func reloadIfTemporarilyUnreadable() {
        guard loadState == .unreadable, unreadableReason == .temporary else { return }
        load()
    }

    public func addFromPicker() async {
        guard canEdit else { return }
        // Said before the picker opens, not after someone has chosen a person.
        guard contacts.count < Self.maximumContacts else {
            problem = .listFull
            return
        }
        switch await picker.pickContact() {
        case .cancelled:
            return
        case .unavailable:
            problem = .pickerUnavailable
        case let .picked(picked):
            switch TrustedContactRules.make(displayName: picked.displayName, rawNumber: picked.phoneNumber, existing: contacts) {
            case let .failure(reason):
                problem = .rejected(reason, number: picked.phoneNumber)
            case let .success(contact):
                commit(contacts + [contact])
            }
        }
    }

    public func remove(id: TrustedContact.ID) {
        guard canEdit else { return }
        commit(contacts.filter { $0.id != id })
    }

    public func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        guard canEdit else { return }
        var reordered = contacts
        reordered.move(fromOffsets: source, toOffset: destination)
        commit(reordered)
    }

    /// Replaces a damaged stored list with an empty one, after the screen has asked
    /// for confirmation. Refused for a list saved by a newer version, which an
    /// update brings back, and for one the device would not hand over, which is
    /// still there.
    public func startNewList() {
        guard loadState == .unreadable, unreadableReason == .damaged else { return }
        do {
            try store.save([])
            contacts = []
            loadState = .loaded
            unreadableReason = nil
        } catch {
            problem = .saveFailed
        }
    }

    private func commit(_ updated: [TrustedContact]) {
        do {
            try store.save(updated)
            contacts = updated
        } catch {
            problem = .saveFailed
        }
    }
}
