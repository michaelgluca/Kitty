import SwiftUI

struct SettingsScreen: View {

    @Environment(TestModeSession.self) private var testMode
    @Environment(\.services) private var services

    var body: some View {
        @Bindable var testMode = testMode
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $testMode.isOn) {
                        Text("settings.testMode.toggle", bundle: .module)
                    }
                    .accessibilityIdentifier("settings.testMode")
                } footer: {
                    Text("settings.testMode.footer", bundle: .module)
                }
                RegionSettingsSection()

                Section {
                    NavigationLink {
                        SupportScreen(tips: services.tips)
                    } label: {
                        Label {
                            Text(SupportCopy.settingsRow)
                        } icon: {
                            Image(systemName: "cup.and.saucer")
                        }
                    }
                    .accessibilityIdentifier("settings.support")
                } footer: {
                    Text(SupportCopy.settingsFooter)
                }

                AboutSection()
            }
            .navigationTitle(Text("tab.settings", bundle: .module))
        }
    }
}
