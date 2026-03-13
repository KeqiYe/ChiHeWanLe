import SwiftData
import Foundation

@Model
final class Tag {
    var id: UUID
    var name: String
    var colorHex: String
    var icon: String
    var preferredTypeRaw: String?
    
    var preferredType: TransactionType? {
        get { 
            guard let raw = preferredTypeRaw, raw != "all" else { return nil }
            return TransactionType(rawValue: raw)
        }
        set { preferredTypeRaw = newValue?.rawValue ?? "all" }
    }
    
    // Reverse relationship: nullify is the default, which is what we want! No cascading delete.
    @Relationship(inverse: \Transaction.tag)
    var transactions: [Transaction]?
    
    init(id: UUID = UUID(), name: String, colorHex: String, icon: String, type: TransactionType? = nil) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.icon = icon
        self.preferredTypeRaw = type?.rawValue ?? "all"
    }
}
