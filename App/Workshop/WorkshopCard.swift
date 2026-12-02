import JBRules
import JBSim
import JBWorld
import SwiftUI

/// The tall card over the globe: a type, one option in each of four slots, the numbers, and saving
/// and buying (Systems Detail 16). What it shows and what it may do is `Workshop`'s, in JBSim.
struct WorkshopCard: View {
    let store: GameStore
    @Binding var workshop: Workshop
    let close: () -> Void

    @State private var designName = ""
    @State private var planeName = ""
    /// What the last save, and the last buy, came to; each is said beside its own button.
    @State private var saveAnswer: String?
    @State private var buyAnswer: String?

    private var world: World { store.world }

    var body: some View {
        VStack(spacing: 8) {
            header
            // Above the scrolling part, so the numbers are in sight whichever slot is being changed.
            typePicker
            numbers
            if let line = workshop.runwayLine(in: world) {
                Text(line).font(.footnote)
            }
            #if DEBUG
            // Phone check for S1.6a only: S1.6 draws the real thing, and removes this line.
            if let line = chartingLine { Text(line).font(.caption2.monospacedDigit()) }
            #endif
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    PlaneSilhouette(spec: workshop.spec, engines: world.planes.type(workshop.spec.type)?.engines ?? 2)
                        .frame(height: 64)
                    ForEach(PartSlot.allCases, id: \.self, content: slot)
                    saveRow
                    buyRow
                    if let problem = store.saveProblem {
                        Text(problem).font(.footnote)
                    }
                }
                .padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .padding([.horizontal, .top], 16)
        .foregroundStyle(.black)
        .background(.white)
        .environment(\.colorScheme, .light)
        .tint(Color(white: 0.2))
        .onChange(of: workshop.spec) { (saveAnswer, buyAnswer) = (nil, nil) }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading) {
                Text("Workshop").font(.headline)
                if let state = store.state {
                    Text("Cash \(dollars(state.cash.dollars))").font(.footnote.monospacedDigit())
                }
                Text(ringCaption).font(.caption).foregroundStyle(Color(white: 0.35))
            }
            Spacer()
            Button("Close", action: close).buttonStyle(.bordered)
        }
    }

    #if DEBUG
    /// `Charted 12 · Just beyond 3 · This design charts: Gander`
    private var chartingLine: String? {
        guard let state = store.state else { return nil }
        let result = Engine.chartingResult(of: state, world: world)
        let design = Command.saveDesign(Design(name: "Preview", spec: workshop.spec))
        let cities = Engine.wouldChart(design, on: state, world: world).compactMap { world.airport($0)?.city }
        let shown = cities.prefix(5).joined(separator: ", ")
        let more = cities.count > 5 ? " +\(cities.count - 5)" : ""
        return "Charted \(result.charted.count) · Just beyond \(result.justBeyond.count)"
            + " · This design charts: \(cities.isEmpty ? "nothing new" : shown + more)"
    }
    #endif

    private var ringCaption: String {
        if let airport = workshop.airport.flatMap(world.airport) {
            "Ring from \(airport.city), with the wind. Tap another airport to move it."
        } else {
            "Tap an airport to see how far this design reaches."
        }
    }

    private var typePicker: some View {
        Picker("Type", selection: Binding(get: { workshop.spec.type },
                                          set: { workshop.choose(type: $0, in: world) })) {
            ForEach(workshop.types(in: world), id: \.id) { type in
                Text(type.name).tag(type.id)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    @ViewBuilder private var numbers: some View {
        if let stats = workshop.stats(in: world) {
            HStack(alignment: .top, spacing: 4) {
                number("Range", "\(whole(stats.rangeKm)) km")
                number("Cruise", "\(whole(stats.cruiseKmh)) km/h")
                number("Seats", "\(stats.seats)")
                number("Runway", "\(whole(stats.runwayNeedM)) m")
                number("Price", dollars(stats.priceDollars))
            }
        }
    }

    private func number(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(Color(white: 0.35))
            Text(value)
                .font(.footnote.monospacedDigit().bold())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func slot(_ slot: PartSlot) -> some View {
        let choices = workshop.choices(for: slot, in: world)
        let offered = choices.filter { $0.offered }
        return VStack(alignment: .leading, spacing: 4) {
            Text(slot.rawValue.capitalized).font(.subheadline.bold())
            HStack(alignment: .top, spacing: 2) {
                ForEach(offered, id: \.id) { choice in
                    option(choice, in: slot)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(2)
            .background(Color(white: 0.9), in: .rect(cornerRadius: 9))
            if offered.count < choices.count {
                Text("Other options come later.").font(.caption2).foregroundStyle(Color(white: 0.35))
            }
        }
    }

    /// A segment that says what it would do before it is tapped.
    private func option(_ choice: Workshop.Choice, in slot: PartSlot) -> some View {
        Button {
            workshop.choose(choice.id, for: slot, in: world)
        } label: {
            VStack(spacing: 2) {
                Text(choice.name).font(.footnote.weight(choice.selected ? .bold : .regular))
                if choice.effects.isEmpty {
                    Text("No change").font(.caption2)
                }
                ForEach(choice.effects, id: \.stat) { effect in
                    Text("\(title(effect.stat)) \(effect.percent > 0 ? "+" : "−")\(abs(effect.percent))%")
                        .font(.caption2.monospacedDigit())
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.vertical, 6)
            .padding(.horizontal, 2)
            .background(choice.selected ? Color.white : Color.clear, in: .rect(cornerRadius: 7))
            .overlay {
                if choice.selected { RoundedRectangle(cornerRadius: 7).stroke(Color(white: 0.3)) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(choice.selected ? .isSelected : [])
    }

    private var saveRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                TextField("Design name", text: $designName)
                    .textFieldStyle(.roundedBorder)
                Button("Save design", action: save).buttonStyle(.bordered)
            }
            if let saveAnswer {
                Text(saveAnswer).font(.footnote)
            }
            if let state = store.state, let id = workshop.savedDesign(in: state), let design = state.designs[id] {
                Text("These parts are saved as “\(design.name)”.").font(.footnote)
            }
        }
    }

    @ViewBuilder private var buyRow: some View {
        if let state = store.state {
            let buying = workshop.buying(in: state, world: world)
            VStack(alignment: .leading, spacing: 4) {
                TextField("Plane name (optional)", text: $planeName)
                    .textFieldStyle(.roundedBorder)
                Button {
                    if case let .ready(id, price) = buying { buy(id, price: price) }
                } label: {
                    Text(buyTitle(buying)).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(reason(buying) != nil)
                if let reason = reason(buying) {
                    Text(reason).font(.footnote)
                }
                if let buyAnswer {
                    Text(buyAnswer).font(.footnote)
                }
            }
        }
    }

    private func buyTitle(_ buying: Workshop.Buying) -> String {
        switch buying {
        case let .ready(_, price), let .cashShort(price, _), let .notSaved(price): "Buy for \(dollars(price))"
        case .unavailable: "Buy"
        }
    }

    /// Why the plane cannot be bought; nil if it can.
    private func reason(_ buying: Workshop.Buying) -> String? {
        switch buying {
        case .ready: nil
        case let .cashShort(_, short): "Not enough cash: \(dollars(short.rounded(.up))) more needed."
        case .notSaved: "Save these parts as a design first."
        case .unavailable: "This design is not offered."
        }
    }

    private func save() {
        let result = store.perform(.saveDesign(Design(name: designName, spec: workshop.spec)))
        switch result {
        case .success:
            saveAnswer = "Design saved."
            designName = ""
        case let .failure(error): saveAnswer = message(error)
        case nil: break
        }
    }

    private func buy(_ id: DesignID, price: Double) {
        let result = store.perform(.buyPlane(id, name: planeName))
        switch result {
        case .success:
            buyAnswer = "Plane bought for \(dollars(price)). It waits for a route."
            planeName = ""
        case let .failure(error): buyAnswer = message(error)
        case nil: break
        }
    }

    private func message(_ error: CommandError) -> String {
        switch error {
        case .badName: "A name is 1 to \(Names.length.upperBound) characters, and not only spaces."
        case .nameTaken: "You already have a design with that name."
        case .unknownOption, .notAvailable, .unknownDesign: "That design is not offered."
        case .insufficientCash: "Not enough cash."
        case .unknownAirport, .repeatedCity, .tooFewStops, .tooManyStops, .unknownPlane, .planeInUse,
             .routeExists, .cannotFly:
            "That can't be done."
        }
    }

    private func title(_ stat: Workshop.Stat) -> String {
        switch stat {
        case .range: "Range"
        case .cruise: "Speed"
        case .runway: "Runway"
        case .seats: "Seats"
        case .price: "Price"
        case .fuelCost: "Fuel"
        }
    }

    private func whole(_ value: Double) -> String {
        value.rounded().formatted(.number.precision(.fractionLength(0)))
    }

    private func dollars(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }
}
