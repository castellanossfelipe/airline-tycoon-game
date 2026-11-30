import JBRules
import JBWorld
import SwiftUI

/// A flat grey side view, nose to the left, that changes with the type and the parts. Grey box: the
/// real portraits are drawn at S6.
struct PlaneSilhouette: View {
    let spec: PlaneSpec
    /// 2 or 4, from the type.
    let engines: Int

    var body: some View {
        Canvas { context, size in
            // Drawn on a 100 x 36 board.
            let scale = min(size.width / 100, size.height / 36)
            context.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 36 * scale) / 2)
            context.scaleBy(x: scale, y: scale)

            func fill(_ path: Path, _ shade: Double) {
                context.fill(path, with: .color(Color(white: shade)))
            }
            func polygon(_ points: [(Double, Double)]) -> Path {
                var path = Path()
                path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
                path.closeSubpath()
                return path
            }

            // A four-engine type is the longer one.
            let nose = engines > 2 ? 4.0 : 12.0
            let tail = engines > 2 ? 96.0 : 90.0
            fill(Path(roundedRect: CGRect(x: nose, y: 14, width: tail - nose, height: 9), cornerRadius: 4.5), 0.55)
            fill(polygon([(tail - 14, 15), (tail - 3, 3), (tail + 2, 3), (tail, 17)]), 0.55)
            fill(polygon([(tail - 12, 19), (tail + 3, 18), (tail + 3, 20), (tail - 10, 21)]), 0.4)

            // The wing seen edge on: a longer or shorter, thicker chord.
            let chord: Double = spec.wings.value == "long-span" ? 36 : spec.wings.value == "short-field" ? 22 : 28
            let thickness: Double = spec.wings.value == "short-field" ? 4.5 : 3
            let wing = CGRect(x: 36, y: 20, width: chord, height: thickness)
            fill(Path(roundedRect: wing, cornerRadius: thickness / 2), 0.35)

            // Power engines are bigger, economy ones slimmer.
            let nacelle: Double = spec.engines.value == "power" ? 7 : spec.engines.value == "economy" ? 4.5 : 5.5
            for x in engines > 2 ? [34.0, 46.0] : [36.0] {
                fill(Path(roundedRect: CGRect(x: x, y: 22, width: 14, height: nacelle), cornerRadius: 2), 0.45)
                fill(Path(CGRect(x: x - 1.5, y: 22 + nacelle / 2 - 5.5, width: 1.2, height: 11)), 0.3)
            }

            // Fuel under the belly.
            if spec.tanks.value != "standard" {
                let long: Double = spec.tanks.value == "ferry" ? 30 : 18
                fill(Path(ellipseIn: CGRect(x: 60, y: 22, width: long, height: 6)), 0.65)
            }
        }
        .accessibilityHidden(true)
    }
}
