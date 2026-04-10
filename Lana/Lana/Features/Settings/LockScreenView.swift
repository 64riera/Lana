//
//  LockScreenView.swift
//  Lana
//
//  Full-screen overlay shown when the app is locked. Attempts
//  biometric authentication on appear. The user can also tap the
//  button to retry manually.
//

import LocalAuthentication
import SwiftUI

struct LockScreenView: View {
    let lockManager: AppLockManager

    var body: some View {
        VStack(spacing: LanaSpacing.xl) {
            Spacer()

            Image(systemName: "lock.fill")
                .font(.system(size: 56))
                .foregroundStyle(Color.lanaAccent)

            Text("Lana is locked")
                .font(.lanaTitle3)
                .foregroundStyle(Color.lanaPrimaryText)

            Text("Authenticate to access your finances")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
                .multilineTextAlignment(.center)

            Button {
                Task { await lockManager.authenticate() }
            } label: {
                Label(
                    "Unlock with \(lockManager.biometricTypeName)",
                    systemImage: biometricIcon
                )
                .font(.lanaBodyEmphasis)
                .foregroundStyle(.white)
                .padding(.horizontal, LanaSpacing.xl)
                .padding(.vertical, LanaSpacing.md)
                .background {
                    Capsule().fill(Color.lanaAccent)
                }
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding(LanaSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lanaBackground)
        .task {
            await lockManager.authenticate()
        }
    }

    private var biometricIcon: String {
        let context = LocalAuthentication.LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        @unknown default: return "lock.open.fill"
        }
    }
}
