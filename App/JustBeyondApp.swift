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
            ContentView(store: store)
        }
    }
}
