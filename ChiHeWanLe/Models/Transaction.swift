import SwiftData
import Foundation

@Model
final class Transaction {
    var id: UUID
    var amount: Double
    var date: Date
    var typeRaw: String
    var note: String
    
    var type: TransactionType {
        get { TransactionType(rawValue: typeRaw) ?? .expense }
        set { typeRaw = newValue.rawValue }
    }
    
    var tag: Tag?
    
    init(id: UUID = UUID(), amount: Double, date: Date = Date(), type: TransactionType, note: String = "", tag: Tag? = nil) {
        self.id = id
        self.amount = amount
        self.date = date
        self.typeRaw = type.rawValue
        self.note = note
        self.tag = tag
    }
}
