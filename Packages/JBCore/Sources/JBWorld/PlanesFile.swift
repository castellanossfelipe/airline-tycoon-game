import Foundation

public enum PlanesFileError: Error, Equatable, Sendable {
    case unreadable(String)
    case noTypes
    case listedTwice(String)
    case noStandardOption(PartSlot)
    /// A number of this entry is one no plane could have.
    case badNumber(String)
}

/// `planes_era3.json`, as `tools/build_planes.py` writes it. The shell reads the bytes.
public enum PlanesFile {
    public static func decode(_ data: Data) throws -> PlaneCatalog {
        let catalog: PlaneCatalog
        do {
            catalog = try JSONDecoder().decode(PlaneCatalog.self, from: data)
        } catch let error as DecodingError {
            throw PlanesFileError.unreadable(String(describing: error))
        }
        guard !catalog.types.isEmpty else { throw PlanesFileError.noTypes }
        var types: Set<PlaneTypeID> = []
        for type in catalog.types {
            guard types.insert(type.id).inserted else { throw PlanesFileError.listedTwice(type.id.value) }
            let numbers = [type.rangeKm, type.cruiseKmh, type.runwayNeedM, type.priceDollars,
                           Double(type.engines), Double(type.seats)]
            guard numbers.allSatisfy({ $0 > 0 }), type.runningCostPerFhDollars >= 0 else {
                throw PlanesFileError.badNumber(type.id.value)
            }
        }
        for slot in PartSlot.allCases {
            var options: Set<PartID> = []
            for option in catalog.options(in: slot) {
                guard options.insert(option.id).inserted else {
                    throw PlanesFileError.listedTwice(option.id.value)
                }
                let multipliers = [option.range, option.cruise, option.runway, option.price,
                                   option.fuelCost, option.fares]
                // A freighter has no passenger seats at all.
                guard multipliers.allSatisfy({ $0 > 0 }), option.seats >= 0 else {
                    throw PlanesFileError.badNumber(option.id.value)
                }
            }
            guard options.contains(.standard) else { throw PlanesFileError.noStandardOption(slot) }
        }
        return catalog
    }
}
