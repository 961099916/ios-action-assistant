import Foundation

struct TriggerSpec: Codable, Equatable, Sendable {
    var type: String
    var hour: Int?
    var minute: Int?
}

struct ActionSpec: Codable, Equatable, Sendable {
    var kind: String
    var shortcutName: String?
    var url: String?
    var confirmTitle: String?
    var confirmDetail: String?
}

/// Built-in / user rule definition (vault §7.2).
struct RuleDefinition: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var title: String
    var bodyTemplate: String?
    var enabled: Bool
    var priority: Int
    var trigger: TriggerSpec
    var cooldownHours: Double
    var quietHoursRespect: Bool
    var when: ConditionNode
    var actions: [ActionSpec]

    /// Effective enabled flag after settings overrides.
    func isEffectivelyEnabled(overrides: [String: Bool]) -> Bool {
        overrides[id] ?? enabled
    }
}

struct RuleHit: Equatable, Identifiable, Sendable {
    var id: UUID
    var ruleId: String
    var title: String
    var firedAt: Date
    var reasonSummary: String
    var contextSnapshot: HealthContext
    var suggestedActions: [ActionSpec]

    init(
        id: UUID = UUID(),
        ruleId: String,
        title: String,
        firedAt: Date = Date(),
        reasonSummary: String,
        contextSnapshot: HealthContext,
        suggestedActions: [ActionSpec]
    ) {
        self.id = id
        self.ruleId = ruleId
        self.title = title
        self.firedAt = firedAt
        self.reasonSummary = reasonSummary
        self.contextSnapshot = contextSnapshot
        self.suggestedActions = suggestedActions
    }
}

/// Condition AST matching bundled JSON `{ "op": "...", ... }`.
indirect enum ConditionNode: Equatable, Sendable {
    case and([ConditionNode])
    case or([ConditionNode])
    case not(ConditionNode)
    case comparison(op: String, left: Operand, right: Operand)
    case isNull(Operand)
    case notNull(Operand)
    case between(value: Operand, low: Operand, high: Operand)
}

enum Operand: Equatable, Sendable {
    case field(String)
    case settings(String)
    case number(Double)
    case string(String)
    case bool(Bool)
    case null
}

extension ConditionNode: Codable {
    private enum CodingKeys: String, CodingKey {
        case op, args, left, right, low, high
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let op = try container.decode(String.self, forKey: .op).lowercased()

        switch op {
        case "and", "or":
            let args = try container.decode([ConditionNode].self, forKey: .args)
            self = op == "and" ? .and(args) : .or(args)
        case "not":
            let args = try container.decode([ConditionNode].self, forKey: .args)
            guard let first = args.first else {
                throw DecodingError.dataCorruptedError(forKey: .args, in: container, debugDescription: "not requires one arg")
            }
            self = .not(first)
        case "isnull":
            self = .isNull(try Self.decodeOperand(container.decode(AnyCodableJSON.self, forKey: .left)))
        case "notnull":
            self = .notNull(try Self.decodeOperand(container.decode(AnyCodableJSON.self, forKey: .left)))
        case "between":
            self = .between(
                value: try Self.decodeOperand(container.decode(AnyCodableJSON.self, forKey: .left)),
                low: try Self.decodeOperand(container.decode(AnyCodableJSON.self, forKey: .low)),
                high: try Self.decodeOperand(container.decode(AnyCodableJSON.self, forKey: .high))
            )
        case "lt", "lte", "gt", "gte", "eq", "neq":
            self = .comparison(
                op: op,
                left: try Self.decodeOperand(container.decode(AnyCodableJSON.self, forKey: .left)),
                right: try Self.decodeOperand(container.decode(AnyCodableJSON.self, forKey: .right))
            )
        default:
            throw DecodingError.dataCorruptedError(forKey: .op, in: container, debugDescription: "Unknown op \(op)")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .and(let args):
            try container.encode("and", forKey: .op)
            try container.encode(args, forKey: .args)
        case .or(let args):
            try container.encode("or", forKey: .op)
            try container.encode(args, forKey: .args)
        case .not(let node):
            try container.encode("not", forKey: .op)
            try container.encode([node], forKey: .args)
        case .isNull(let operand):
            try container.encode("isNull", forKey: .op)
            try container.encode(Self.encodeOperand(operand), forKey: .left)
        case .notNull(let operand):
            try container.encode("notNull", forKey: .op)
            try container.encode(Self.encodeOperand(operand), forKey: .left)
        case .between(let value, let low, let high):
            try container.encode("between", forKey: .op)
            try container.encode(Self.encodeOperand(value), forKey: .left)
            try container.encode(Self.encodeOperand(low), forKey: .low)
            try container.encode(Self.encodeOperand(high), forKey: .high)
        case .comparison(let op, let left, let right):
            try container.encode(op, forKey: .op)
            try container.encode(Self.encodeOperand(left), forKey: .left)
            try container.encode(Self.encodeOperand(right), forKey: .right)
        }
    }

    private static func decodeOperand(_ json: AnyCodableJSON) throws -> Operand {
        switch json {
        case .null:
            return .null
        case .bool(let value):
            return .bool(value)
        case .number(let value):
            return .number(value)
        case .string(let value):
            if value.hasPrefix("settings.") {
                return .settings(String(value.dropFirst("settings.".count)))
            }
            return .field(value)
        case .object(let object):
            if let settings = object["settings"], case .string(let key) = settings {
                return .settings(key)
            }
            if let field = object["field"], case .string(let key) = field {
                return .field(key)
            }
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Unsupported operand object"))
        case .array:
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Operand cannot be array"))
        }
    }

    private static func encodeOperand(_ operand: Operand) -> AnyCodableJSON {
        switch operand {
        case .null: return .null
        case .bool(let value): return .bool(value)
        case .number(let value): return .number(value)
        case .string(let value): return .string(value)
        case .field(let name): return .string(name)
        case .settings(let name): return .object(["settings": .string(name)])
        }
    }
}

/// Minimal JSON value box for flexible operand decoding.
enum AnyCodableJSON: Codable, Equatable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([AnyCodableJSON])
    case object([String: AnyCodableJSON])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(Int.self) {
            self = .number(Double(value))
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([AnyCodableJSON].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: AnyCodableJSON].self) {
            self = .object(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }
}
