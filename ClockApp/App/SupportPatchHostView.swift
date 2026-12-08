//
//  SupportPatchHostView.swift
//  ClockApp
//
//  Puerta de entrada al proyecto EXTERNAL BLZ X integrado en ClockApp.
//  Se presenta en pantalla completa al elegir "Paris" en Reloj mundial → Agregar ciudad.
//

import SwiftUI
import SupportPatchCore

struct SupportPatchHostView: View {
    @Binding var isPresented: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            SupportPatchRootView()

            Button {
                isPresented = false
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.45))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .opacity(0.75)
            .padding(.trailing, 6)
            .padding(.top, 2)
            .accessibilityLabel("Close")
        }
        .preferredColorScheme(.dark)
    }
}
