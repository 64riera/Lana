//
//  SettingsView.swift
//  Lana
//
//  App settings screen. Fase 12 scope: security & privacy section
//  (biometric lock, auto-lock timeout, hide amounts, encrypted
//  backup export). Future phases add currency, appearance, and
//  premium-related settings.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.repositories) private var repositories

    let lockManager: AppLockManager

    @Environment(\.isPremium) private var isPremium
    @Environment(\.cloudSyncManager) private var cloudSyncManager
    @State private var showingPaywall: Bool = false
    @State private var anthropicAPIKey: String = UserDefaults.standard.string(forKey: "anthropicAPIKey") ?? ""
    @State private var showingBackupPassword: Bool = false
    @State private var backupPassword: String = ""
    @State private var backupConfirmPassword: String = ""
    @State private var showingShareSheet: Bool = false
    @State private var backupURL: URL?
    @State private var backupError: String?
    @State private var isExporting: Bool = false

    var body: some View {
        Form {
            premiumSection
            if isPremium {
                cloudSyncSection
                aiSection
            }
            securitySection
            privacySection
            backupSection
            aboutSection
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .alert(
            "Export encrypted backup",
            isPresented: $showingBackupPassword
        ) {
            SecureField("Password", text: $backupPassword)
            SecureField("Confirm password", text: $backupConfirmPassword)
            Button("Export") { exportBackup() }
                .disabled(backupPassword.count < 4 || backupPassword != backupConfirmPassword)
            Button("Cancel", role: .cancel) {
                backupPassword = ""
                backupConfirmPassword = ""
            }
        } message: {
            Text("Choose a password to encrypt your backup. You will need it to restore.")
        }
        .alert(
            "Backup failed",
            isPresented: .init(
                get: { backupError != nil },
                set: { if !$0 { backupError = nil } }
            )
        ) {
            Button("OK") { backupError = nil }
        } message: {
            if let backupError {
                Text(verbatim: backupError)
            }
        }
        .sheet(isPresented: $showingShareSheet) {
            if let backupURL {
                BackupShareSheet(items: [backupURL])
            }
        }
    }

    // MARK: - Premium

    private var premiumSection: some View {
        Section {
            if isPremium {
                Label {
                    HStack {
                        Text("Lana Premium")
                        Spacer()
                        Text("Active")
                            .font(.lanaSubheadline)
                            .foregroundStyle(Color.lanaAccent)
                    }
                } icon: {
                    Image(systemName: "crown.fill")
                        .foregroundStyle(Color.lanaAccent)
                }
            } else {
                Button {
                    showingPaywall = true
                } label: {
                    Label {
                        HStack {
                            Text("Upgrade to Premium")
                            Spacer()
                            PremiumBadge()
                        }
                    } icon: {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(Color.lanaAccent)
                    }
                }
            }
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView()
        }
    }

    // MARK: - AI features

    private var aiSection: some View {
        Section {
            SecureField("API key", text: $anthropicAPIKey)
                .font(.lanaBody)
                .onChange(of: anthropicAPIKey) { _, newValue in
                    UserDefaults.standard.set(newValue, forKey: "anthropicAPIKey")
                }
        } header: {
            Text("AI Features")
        } footer: {
            Text("Enter your Anthropic API key to enable receipt scanning and AI-powered category suggestions.")
        }
    }

    // MARK: - Cloud sync

    private var cloudSyncSection: some View {
        Section {
            if let syncManager = cloudSyncManager {
                Toggle(isOn: Binding(
                    get: { syncManager.isCloudSyncEnabled },
                    set: { syncManager.isCloudSyncEnabled = $0 }
                )) {
                    Label("iCloud sync", systemImage: "icloud.fill")
                }

                if syncManager.isCloudSyncEnabled {
                    HStack {
                        Text("Status")
                        Spacer()
                        syncStatusLabel(syncManager.syncStatus)
                    }
                }
            }
        } header: {
            Text("Cloud")
        } footer: {
            if cloudSyncManager?.isCloudSyncEnabled == true {
                if cloudSyncManager?.iCloudAccountAvailable == false {
                    Text("Sign in to iCloud in Settings to enable sync.")
                } else {
                    Text("Your data syncs automatically across all devices signed in to the same iCloud account. Changes take effect on the next app launch.")
                }
            } else {
                Text("Enable to sync your data across all your devices via iCloud.")
            }
        }
    }

    private func syncStatusLabel(_ status: CloudSyncManager.SyncStatus) -> some View {
        Group {
            switch status {
            case .disabled:
                Text("Off")
                    .foregroundStyle(Color.lanaSecondaryText)
            case .noAccount:
                Label("No iCloud account", systemImage: "exclamationmark.triangle.fill")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaWarning)
            case .syncing:
                HStack(spacing: LanaSpacing.xs) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Syncing")
                }
                .foregroundStyle(Color.lanaSecondaryText)
            case .synced:
                Label("Synced", systemImage: "checkmark.icloud.fill")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSuccess)
            case let .error(message):
                Label(message, systemImage: "exclamationmark.icloud.fill")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaExpense)
                    .lineLimit(1)
            }
        }
    }

    // MARK: - Security

    private var securitySection: some View {
        Section {
            if lockManager.isBiometricAvailable {
                Toggle(isOn: Binding(
                    get: { lockManager.isAppLockEnabled },
                    set: { lockManager.isAppLockEnabled = $0 }
                )) {
                    Label(
                        "Lock with \(lockManager.biometricTypeName)",
                        systemImage: "lock.fill"
                    )
                }
            } else {
                HStack {
                    Label("Biometric lock", systemImage: "lock.fill")
                    Spacer()
                    Text("Not available")
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                }
            }

            if lockManager.isAppLockEnabled {
                Picker(selection: Binding(
                    get: { lockManager.autoLockMinutes },
                    set: { lockManager.autoLockMinutes = $0 }
                )) {
                    Text("Immediately").tag(0)
                    Text("After 1 minute").tag(1)
                    Text("After 5 minutes").tag(5)
                    Text("After 15 minutes").tag(15)
                } label: {
                    Text("Auto-lock")
                }
            }
        } header: {
            Text("Security")
        } footer: {
            if lockManager.isAppLockEnabled {
                Text("The app will lock after the chosen time in the background.")
            }
        }
    }

    // MARK: - Privacy

    private var privacySection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { lockManager.hideAmounts },
                set: { lockManager.hideAmounts = $0 }
            )) {
                Label("Hide amounts", systemImage: "eye.slash.fill")
            }
        } header: {
            Text("Privacy")
        } footer: {
            Text("Replaces all monetary values with dots so you can use the app discreetly.")
        }
    }

    // MARK: - Backup

    private var backupSection: some View {
        Section {
            Button {
                showingBackupPassword = true
            } label: {
                Label {
                    Text("Export encrypted backup")
                } icon: {
                    if isExporting {
                        ProgressView()
                    } else {
                        Image(systemName: "lock.doc.fill")
                    }
                }
            }
            .disabled(isExporting)
        } header: {
            Text("Data")
        } footer: {
            Text("Exports all your data as an encrypted file. Keep the password safe — it cannot be recovered.")
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        Section {
            HStack {
                Text("Version")
                Spacer()
                Text(verbatim: appVersion)
                    .foregroundStyle(Color.lanaSecondaryText)
            }
        } header: {
            Text("About")
        }
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    // MARK: - Export action

    private func exportBackup() {
        guard let repositories, backupPassword.count >= 4 else { return }
        let password = backupPassword
        backupPassword = ""
        backupConfirmPassword = ""
        isExporting = true

        Task {
            do {
                let url = try await BackupExporter.export(
                    repositories: repositories,
                    password: password
                )
                backupURL = url
                showingShareSheet = true
            } catch {
                backupError = error.localizedDescription
            }
            isExporting = false
        }
    }
}

// MARK: - Share sheet

private struct BackupShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
