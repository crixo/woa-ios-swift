import Foundation

struct RequiredFieldsConfiguration: Decodable, Equatable {
    private(set) var fields: [RequiredField]

    init(fields: [RequiredField] = []) {
        self.fields = fields
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fields = try container.decode([RequiredField].self, forKey: .data)
    }

    func isRequired(
        entity: String,
        field: String,
        apiRequired: Bool = false,
        dateField: Bool = false
    ) -> Bool {
        apiRequired
            || dateField
            || fields.contains {
                $0.entity.caseInsensitiveCompare(entity) == .orderedSame
                    && $0.field.caseInsensitiveCompare(field) == .orderedSame
            }
    }

    private enum CodingKeys: String, CodingKey {
        case data
    }
}

struct RequiredField: Codable, Equatable {
    let entity: String
    let field: String
}
