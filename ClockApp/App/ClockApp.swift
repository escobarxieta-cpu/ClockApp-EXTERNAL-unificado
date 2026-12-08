//
//  ClockApp.swift
//  ClockApp
//
//  Created by Pedro Rojas on 20/01/26.
//

import SwiftUI
import SupportPatchCore

@main
struct ClockApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    // Mientras el módulo EXTERNAL esté en pantalla lo consume él mismo;
                    // si llega con la app cerrada, se guarda para cuando se abra.
                    SupportPatchPendingImport.url = url
                }
        }
    }
}
