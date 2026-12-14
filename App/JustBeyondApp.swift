//
//  JustBeyondApp.swift
//  JustBeyond
//
//  Created by Felipe on 11/25/26.
//

import JBGeo
import SwiftUI

@main
struct JustBeyondApp: App {
    /// One game for the whole app: a second iPad window must not save over the first from a copy.
    @State private var store = GameStore(airports: Airports.bundled, planes: Planes.bundled,
                                         wind: Winds.bundled ?? .calm)

    var body: some Scene {
        WindowGroup {
            if StressRun.isOn {
                // `-jbStress`: time the globe on a fixed scene; the game and its save stay shut.
                StressScreen()
            } else {
                ContentView(store: store)
            }
        }
    }
}
