import Foundation

/// Reads the bundled catalog once. There is no network.
enum CatalogRepository {
    enum LoadError: Error {
        case missingFile
        case unsupportedSchema(Int)
    }

    static func loadBundled(from bundle: Bundle = .main) throws -> Catalog {
        guard let url = bundle.url(forResource: "catalog", withExtension: "json", subdirectory: "data") else {
            throw LoadError.missingFile
        }
        return try decode(Data(contentsOf: url))
    }

    static func decode(_ data: Data) throws -> Catalog {
        let catalog = try JSONDecoder().decode(Catalog.self, from: data)
        guard catalog.schemaVersion == 1 else { throw LoadError.unsupportedSchema(catalog.schemaVersion) }
        return catalog
    }
}
