import OSLog
import SwiftUI

struct ContentView: View {
    var body: some View {
        SpikeScreen()
            // Nothing draws the airports until S0.4; this shows that the app can load them.
            .task {
                let count = Airports.bundled.count
                Logger(subsystem: "JustBeyond", category: "World").notice("Loaded \(count) airports")
            }
    }
}

#Preview {
    ContentView()
}
