import SwiftUI

extension View {
    /// Marca si la vista está mayormente visible dentro del scroll. En iOS 17 se aproxima con
    /// aparecer/desaparecer.
    @ViewBuilder
    func tracksOnScreen(_ isOnScreen: Binding<Bool>, threshold: Double = 0.6) -> some View {
        if #available(iOS 18.0, *) {
            onScrollVisibilityChange(threshold: threshold) { isOnScreen.wrappedValue = $0 }
        } else {
            onAppear { isOnScreen.wrappedValue = true }
                .onDisappear { isOnScreen.wrappedValue = false }
        }
    }
}
