import JBSim
import SwiftUI

/// The card that says what a drawn route would come to, before it is opened (Design Language 5.1).
/// Its words are `RouteCard`'s, in JBSim.
struct RouteCardView: View {
    let card: RouteCard
    let open: () -> Void
    let changePlane: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Capsule()
                .fill(Color(white: 0.7))
                .frame(width: 36, height: 5)
                .accessibilityHidden(true)
            PlaneSilhouette(spec: card.spec, engines: card.engines)
                .frame(height: 48)
            Text(card.title).font(.headline)
            VStack(spacing: 2) {
                // The two directions can read alike, so they are told apart by their place.
                ForEach(Array(card.lines.enumerated()), id: \.offset) { _, line in
                    Text(line).font(.subheadline.monospacedDigit())
                }
            }
            Text(card.consequence).font(.footnote.bold())
            HStack {
                Button("Change plane", action: changePlane)
                    .buttonStyle(.bordered)
                    .disabled(!card.canChangePlane)
                Button("Open route", action: open)
                    .buttonStyle(.borderedProminent)
                    .disabled(!card.canOpen)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.black)
        .tint(Color(white: 0.2))
        .environment(\.colorScheme, .light)
        .padding(12)
        .frame(maxWidth: 360)
        .background(.white.opacity(0.95), in: .rect(cornerRadius: 12))
        .padding([.horizontal, .bottom], 16)
        // Dragged down, it goes.
        .gesture(DragGesture(minimumDistance: 20).onEnded { drag in
            if drag.translation.height > 40 { dismiss() }
        })
        .accessibilityAction(.escape, dismiss)
    }
}
