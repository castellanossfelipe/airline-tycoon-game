import SwiftUI

/// A card's one primary action: an ink-black pill. Kept here so that S1.6 can restyle it.
struct InkPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(.black.opacity(configuration.isPressed ? 0.7 : 1), in: .capsule)
            .contentShape(.capsule)
    }
}
