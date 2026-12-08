//
//  SupportPatchEntry.swift
//  SupportPatchCore
//
//  Punto de entrada público del proyecto EXTERNAL BLZ X (SupportPatch) cuando se
//  ejecuta integrado dentro de ClockApp.
//
//  Este archivo NO forma parte del proyecto EXTERNAL original: solo reproduce el
//  contenido del WindowGroup de su App.swift para poder presentarlo en pantalla
//  completa desde ClockApp, reutilizando sus mismas vistas y su mismo estado.
//

import SwiftUI
import UIKit

/// Arranque único del módulo EXTERNAL (equivalente al `init()` de su `App`).
@MainActor
enum SupportPatchLaunch {
    private static var didPrepare = false

    static func prepare() {
        guard !didPrepare else { return }
        didPrepare = true
        setupLogCapture()
        PairingController.removeLegacyTransportLogs()
        SecuritySuiteProbe.denyDebugger()
        ["activation_granted", "activation_account", "activation_password", "activation_uuid", "activation_expires_at"]
            .forEach(UserDefaults.standard.removeObject(forKey:))
        log("app: SupportPatch integrado en ClockApp — iOS \(AppInfo.osVersion) (\(AppInfo.osBuild)) \(AppInfo.machineName)")
    }
}

/// URLs recibidas por la app cuando el módulo EXTERNAL todavía no está en pantalla
/// (por ejemplo al abrir un paquete `.3105` desde Archivos).
public enum SupportPatchPendingImport {
    @MainActor
    public static var url: URL?
}

/// Vista raíz del proyecto EXTERNAL BLZ X: login (KeyAuth) en pantalla completa,
/// onboarding y luego el mismo orden de pantallas que ya tiene el proyecto.
public struct SupportPatchRootView: View {
    @StateObject private var appState = AppState()
    @StateObject private var licenseState = LicenseAuthState()
    @StateObject private var patchDraftCoordinator = PatchDraftCoordinator()
    @StateObject private var fileOperationCoordinator = FileOperationCoordinator()

    @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.english.rawValue
    @State private var showOnboarding = OnboardingStore.shouldShow()
    @State private var showAttribution = false
    @State private var updateOffer: AppUpdateChecker.Offer?
    @Environment(\.scenePhase) private var scenePhase

    @MainActor
    public init() {
        SupportPatchLaunch.prepare()
    }

    private var language: AppLanguage {
        AppLanguage(rawValue: languageCode) ?? .english
    }

    private func checkForUpdate() {
        Task {
            guard let offer = await AppUpdateChecker.check() else { return }
            await MainActor.run { updateOffer = offer }
        }
    }

    public var body: some View {
        Group {
            if appState.securityBlocked {
                SecurityBlockView(reason: appState.securityMessage)
            } else if !licenseState.isAuthorized {
                LicenseLoginView()
                    .environmentObject(licenseState)
                    .environment(\.appLanguage, .spanish)
                    .environment(\.locale, AppLanguage.spanish.locale)
            } else {
                ZStack {
                    ContentView()
                        .environmentObject(appState)
                        .environmentObject(licenseState)
                        .environmentObject(patchDraftCoordinator)
                        .environmentObject(fileOperationCoordinator)
                        .environment(\.appLanguage, language)
                        .environment(\.locale, language.locale)
                        .opacity(showOnboarding ? 0 : 1)
                        .allowsHitTesting(!showOnboarding)

                    if showOnboarding {
                        OnboardingView {
                            OnboardingStore.markCompleted()
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                                showOnboarding = false
                            }
                            appState.detectSupport()
                            checkForUpdate()
                        }
                        .environment(\.appLanguage, language)
                        .environment(\.locale, language.locale)
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                        .zIndex(1)
                    }
                }
            }
        }
        .displayIdentityAttribution(
            isPresented: $showAttribution,
            enabled: licenseState.isAuthorized && !showOnboarding
        )
        .preferredColorScheme(.dark)
        .tint(AppTheme.accent)
        .sheet(isPresented: $showAttribution) {
            DisplayAttributionSheet()
        }
        .alert(item: $updateOffer) { offer in
            Alert(
                title: Text(language.text("update.title")),
                message: Text(language.text("update.message", offer.version)),
                primaryButton: .default(Text(language.text("update.agree"))) {
                    UIApplication.shared.open(offer.url)
                },
                secondaryButton: .cancel(Text(language.text("update.dismiss"))) {
                    AppUpdateChecker.dismiss(version: offer.version)
                }
            )
        }
        .onOpenURL { url in
            SupportPatchPendingImport.url = nil
            patchDraftCoordinator.presentImport(url)
        }
        .onAppear {
            appState.evaluateRuntimeSecurity()
            if licenseState.isAuthorized && !showOnboarding {
                appState.detectSupport()
                checkForUpdate()
            }
            if let pending = SupportPatchPendingImport.url {
                SupportPatchPendingImport.url = nil
                patchDraftCoordinator.presentImport(pending)
            }
        }
        .onChange(of: licenseState.isAuthorized) { isAuthorized in
            guard isAuthorized, !showOnboarding else { return }
            appState.detectSupport()
            checkForUpdate()
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            appState.evaluateRuntimeSecurity()
            guard licenseState.isAuthorized, !showOnboarding else { return }
            appState.detectSupport()
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                guard scenePhase == .active else { continue }
                appState.evaluateRuntimeSecurity()
            }
        }
    }
}
