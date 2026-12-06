
import SwiftUI

struct SettingsView: View {

    @Environment(TaskForgeStore.self) private var store
    @Environment(AuthManager.self) private var auth

    @State private var notificationsEnabled = true

    var body: some View {

        Form {

            // MARK: - Profile

            Section("Profile") {

                HStack(spacing: 14) {

                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(TaskForgeTheme.purple)

                    VStack(alignment: .leading) {

                        Text(store.username)
                            .font(.headline)

                        Text("Level \(store.level)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)

                LabeledContent(
                    "Available Points",
                    value: "\(store.points)"
                )
            }

            // MARK: - Preferences

            Section("Preferences") {

                Toggle(
                    "Notifications",
                    isOn: $notificationsEnabled
                )
            }

            // MARK: - Integrations

            Section("Integrations") {

                NavigationLink {
                    CalendarSyncView()
                } label: {

                    Label(
                        "Google Calendar",
                        systemImage: "calendar"
                    )
                }

                Text("Connect your Google account to synchronize tasks and calendar events.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // MARK: - Account

            Section("Account") {

                Button("Sign Out", role: .destructive) {
                    auth.logout()
                }
            }

            // MARK: - About

            Section("About") {

                LabeledContent(
                    "App Version",
                    value: "1.0.0"
                )

                LabeledContent(
                    "Application",
                    value: "TaskForge"
                )
            }
        }
        .scrollContentBackground(.hidden)
        .background(TaskForgeTheme.background)
        .navigationTitle("Settings")
    }
}
