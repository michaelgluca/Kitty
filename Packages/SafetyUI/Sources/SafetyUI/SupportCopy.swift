import Foundation
import SafetyServices

enum SupportCopy {

    static var settingsRow: String { Strings.localized("support.settings.row") }
    static var settingsFooter: String { Strings.localized("support.settings.footer") }
    static var title: String { Strings.localized("support.title") }
    static var intro: String { Strings.localized("support.intro") }
    static var optionsHeader: String { Strings.localized("support.options.header") }
    static var loading: String { Strings.localized("support.state.loading") }
    static var unavailable: String { Strings.localized("support.state.unavailable") }
    static var retry: String { Strings.localized("support.retry") }
    static var privacyNote: String { Strings.localized("support.privacy") }

    static func message(for result: SupportModel.Result) -> String {
        switch result {
        case .thanks: Strings.localized("support.result.thanks")
        case .pending: Strings.localized("support.result.pending")
        case .failed: Strings.localized("support.result.failed")
        }
    }

    /// Read by VoiceOver for a tip button, such as "Small coffee, £0.99".
    static func accessibilityLabel(for option: TipOption) -> String {
        String(format: Strings.localized("support.option.accessibility"), option.displayName, option.displayPrice)
    }
}
