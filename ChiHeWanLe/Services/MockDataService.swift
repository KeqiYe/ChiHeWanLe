import Foundation
import SwiftData

struct MockDataService {
    @MainActor
    static func seedData(modelContext: ModelContext) {
        // 1. Clear existing transactions (optional, keep tags)
        let txFetch = FetchDescriptor<Transaction>()
        if let existingTxs = try? modelContext.fetch(txFetch) {
            for tx in existingTxs {
                modelContext.delete(tx)
            }
        }
        
        // 2. Ensure we have tags with correct types
        let tagFetch = FetchDescriptor<Tag>()
        let existingTags = (try? modelContext.fetch(tagFetch)) ?? []
        
        // Update existing tags types
        for tag in existingTags {
            if tag.name == "工资" {
                tag.preferredType = .income
            } else if ["餐饮", "交通", "购物", "娱乐"].contains(tag.name) {
                tag.preferredType = .expense
            }
        }
        
        let tagsByName = Dictionary(uniqueKeysWithValues: existingTags.map { ($0.name, $0) })
        
        let calendar = Calendar.current
        let now = Date()
        
        // 3. Generate Transactions for last 30 days
        for i in 0..<30 {
            guard let date = calendar.date(byAdding: .day, value: -i, to: now) else { continue }
            
            // Daily expenses
            let fnbTag = tagsByName["餐饮"]
            let transportTag = tagsByName["交通"]
            let entertainmentTag = tagsByName["娱乐"]
            
            // Lunch
            modelContext.insert(Transaction(amount: Double.random(in: 20...60), date: date, type: .expense, note: "午餐", tag: fnbTag))
            
            // Transport
            if Double.random(in: 0...1) > 0.3 {
                modelContext.insert(Transaction(amount: Double.random(in: 2...10), date: date, type: .expense, note: "地铁", tag: transportTag))
            }
            
            // Random extras
            if i % 3 == 0 {
                modelContext.insert(Transaction(amount: Double.random(in: 100...300), date: date, type: .expense, note: "购物", tag: tagsByName["购物"]))
            }
            
            if i % 7 == 0 {
                modelContext.insert(Transaction(amount: Double.random(in: 50...150), date: date, type: .expense, note: "周末娱乐", tag: entertainmentTag))
            }
            
            // Salary (once a month)
            if i == 15 {
                modelContext.insert(Transaction(amount: 15000, date: date, type: .income, note: "工资发放", tag: tagsByName["工资"]))
            }
        }
        
        try? modelContext.save()
    }
}
