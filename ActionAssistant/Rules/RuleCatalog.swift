import Foundation

enum RuleCatalogError: LocalizedError {
    case missingBundleResource
    case decodeFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingBundleResource:
            return "未找到内置规则 builtin-rules.json"
        case .decodeFailed(let message):
            return "解析内置规则失败：\(message)"
        }
    }
}

enum RuleCatalog {
    /// Load bundled rules only — never fetches remotely.
    static func loadBuiltIn(from bundle: Bundle = .main) throws -> [RuleDefinition] {
        guard let url = bundle.url(forResource: "builtin-rules", withExtension: "json") else {
            throw RuleCatalogError.missingBundleResource
        }
        let data = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode([RuleDefinition].self, from: data)
        } catch {
            throw RuleCatalogError.decodeFailed(error.localizedDescription)
        }
    }

    static func loadBuiltInOrEmpty(from bundle: Bundle = .main) -> [RuleDefinition] {
        (try? loadBuiltIn(from: bundle)) ?? []
    }
}
