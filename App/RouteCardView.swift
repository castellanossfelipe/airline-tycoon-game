import JBSim
import JBWorld
import SwiftUI

/// The card that says whether a drawn route can be flown, why not, and what next, before anything
/// is opened (Design Language 5.1). Its words are `PlanCard`'s, in JBSim.
struct RouteCardView: View {
    /// Another airport the finger may have meant.
    struct Other: Identifiable {
        var id: AirportID
        var city: String
    }

    let card: PlanCard
    /// The "Did you mean" chips (Systems Detail 16.3 item 6).
    let alsoHere: [Other]
    /// Why the last tap changed nothing, if it did not.
    let note: String?
    let canUndo: Bool
    /// The most of the screen's height the card may take before it scrolls.
    let maxHeight: CGFloat
    /// The pen's red, which ties a band reason to the stretch on the globe.
    let penRed: Color
    let choose: (AirportID) -> Void
    let open: () -> Void
    let openWorkshop: () -> Void
    let changePlane: () -> Void
    let undo: () -> Void
    let dismiss: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            // Outside the scrolling part, so that it can always be shut.
            header
                .gesture(swipeDown)
            ViewThatFits(in: .vertical) {
                details
                    .contentShape(.rect)
                    .gesture(swipeDown)
                ScrollView { details }
            }
        }
        .foregroundStyle(.black)
        .tint(Color(white: 0.2))
        .environment(\.colorScheme, .light)
        .frame(maxWidth: 360)
        .background(.white.opacity(0.95), in: .rect(cornerRadius: 12))
        .padding([.horizontal, .bottom], 16)
        .frame(maxHeight: maxHeight, alignment: .bottom)
        .accessibilityAction(.escape, dismiss)
    }

    private var swipeDown: some Gesture {
        DragGesture(minimumDistance: 20).onEnded { drag in
            if drag.translation.height > 40 { dismiss() }
        }
    }

    private var header: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color(white: 0.7))
                .frame(width: 36, height: 5)
                .padding(.top, 8)
                .accessibilityHidden(true)
            HStack(alignment: .top, spacing: 4) {
                Text(card.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 10)
                Button(action: dismiss) {
                    Image(systemName: "xmark")
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }
            .padding(.leading, 12)
        }
        .contentShape(.rect)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(card.subtitle).font(.subheadline.monospacedDigit())
            if !alsoHere.isEmpty { chips }
            PlaneSilhouette(spec: card.spec, engines: card.engines)
                .frame(height: 40)
            // VoiceOver reads the verdict, the reason and the fix in one go.
            Text(card.headline)
                .font(.body.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel([card.headline, card.reason, card.fix].compactMap { $0 }.joined(separator: " "))
            if let reason = card.reason {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if card.failure == .band {
                        Capsule().fill(penRed).frame(width: 14, height: 4)
                    }
                    Text(reason).font(.footnote).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityHidden(true)
            }
            if !card.rows.isEmpty { table }
            if let fix = card.fix {
                Text(fix)
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
            }
            if let note {
                Text(note).font(.footnote.bold()).fixedSize(horizontal: false, vertical: true)
            }
            buttons
            if card.verdict == .works {
                Text("Tap a lit city to go on.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            if card.verdict == .fails {
                Text("Tap a lit city to try somewhere else, or Undo.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding([.horizontal, .bottom], 12)
    }

    private var chips: some View {
        // One under another when a row of them would not fit.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { chipItems }
            VStack(alignment: .leading, spacing: 6) { chipItems }
        }
        .font(.footnote)
    }

    @ViewBuilder private var chipItems: some View {
        Text("Did you mean")
        ForEach(alsoHere) { other in
            Button(other.city) { choose(other.id) }
                .buttonStyle(.bordered)
        }
    }

    /// Two columns, one for each direction; at the largest text sizes, one under the other. A line of
    /// three stops or more has a row for each direction instead, named by both its ends.
    @ViewBuilder private var table: some View {
        if card.rows.count > 2 && !typeSize.isAccessibilitySize {
            Grid(alignment: .trailing, horizontalSpacing: 12, verticalSpacing: 4) {
                GridRow {
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    Text("Spare range").font(.footnote.bold()).accessibilityHidden(true)
                    Text("Flight time").font(.footnote.bold()).accessibilityHidden(true)
                }
                ForEach(card.rows, id: \.columnTitle) { row in
                    GridRow {
                        Text(row.columnTitle).font(.footnote).gridColumnAlignment(.leading)
                            .accessibilityHidden(true)
                        cell(row.spare, spoken: spokenSpare(row))
                        cell(row.time, spoken: spokenTime(row))
                    }
                }
            }
        } else if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(card.rows, id: \.columnTitle) { row in
                    VStack(alignment: .leading) {
                        Text(row.columnTitle).font(.footnote.bold()).accessibilityHidden(true)
                        cell("Spare range \(row.spare)", spoken: spokenSpare(row))
                        cell("Flight time \(row.time)", spoken: spokenTime(row))
                    }
                }
            }
        } else {
            Grid(alignment: .trailing, horizontalSpacing: 12, verticalSpacing: 4) {
                GridRow {
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    ForEach(card.rows, id: \.columnTitle) { row in
                        Text(row.columnTitle).font(.footnote.bold()).accessibilityHidden(true)
                    }
                }
                GridRow {
                    Text("Spare range").font(.footnote).gridColumnAlignment(.leading).accessibilityHidden(true)
                    ForEach(card.rows, id: \.columnTitle) { row in
                        cell(row.spare, spoken: spokenSpare(row))
                    }
                }
                GridRow {
                    Text("Flight time").font(.footnote).accessibilityHidden(true)
                    ForEach(card.rows, id: \.columnTitle) { row in
                        cell(row.time, spoken: spokenTime(row))
                    }
                }
            }
        }
    }

    private func cell(_ text: String, spoken: String) -> some View {
        Text(text)
            .font(.footnote.monospacedDigit())
            .accessibilityLabel(spoken)
    }

    /// "to Bermuda": the column's title as it reads mid-sentence.
    private func direction(_ row: PlanCard.Row) -> String {
        // A leg of a line names both its ends: "New York → Gander".
        let ends = row.columnTitle.components(separatedBy: " → ")
        if ends.count == 2 { return "from \(ends[0]) to \(ends[1])" }
        return row.columnTitle.prefix(1).lowercased() + row.columnTitle.dropFirst()
    }

    private func spokenSpare(_ row: PlanCard.Row) -> String {
        let value = row.spare == "—" ? "none"
            : row.spare.replacingOccurrences(of: "−", with: "minus ")
                .replacingOccurrences(of: " km", with: " kilometres")
        return "Spare range \(direction(row)) \(value)"
    }

    private func spokenTime(_ row: PlanCard.Row) -> String {
        "Flight time \(direction(row)) \(row.time)"
    }

    private var buttons: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            if canUndo {
                Button("Undo", action: undo)
                    .buttonStyle(.borderless)
                    .frame(minHeight: 44)
            }
            if card.canChangePlane {
                Button("Change plane", action: changePlane)
                    .buttonStyle(.borderless)
                    .frame(minHeight: 44)
            }
            switch card.primary {
            case .openRoute:
                Button("Open route", action: open).buttonStyle(InkPillStyle())
            case .openWorkshop:
                Button("Open workshop", action: openWorkshop).buttonStyle(InkPillStyle())
            case .none:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity)
    }
}
