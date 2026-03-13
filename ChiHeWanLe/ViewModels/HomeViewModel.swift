import Foundation
import SwiftData

struct ExpenseSummary: Identifiable {
    let id = UUID()
    let tag: String
    let amount: Double
    let colorHex: String
}

struct IncomeExpenseSummary: Identifiable {
    let id = UUID()
    let type: String
    let amount: Double
    let colorHex: String
}

@Observable
class HomeViewModel {
    
    func recentExpenseStats(transactions: [Transaction], days: Int) -> [ExpenseSummary] {
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        
        let recentExpenses = transactions.filter { 
            $0.type == .expense && $0.date >= startDate 
        }
        
        var tagTotals: [String: (amount: Double, colorHex: String)] = [:]
        
        for tx in recentExpenses {
            let tagName = tx.tag?.name ?? "未分类"
            let color = tx.tag?.colorHex ?? "#999999"
            
            if let existing = tagTotals[tagName] {
                tagTotals[tagName] = (existing.amount + tx.amount, existing.colorHex)
            } else {
                tagTotals[tagName] = (tx.amount, color)
            }
        }
        
        let sorted = tagTotals.map { ExpenseSummary(tag: $0.key, amount: $0.value.amount, colorHex: $0.value.colorHex) }
            .sorted { $0.amount > $1.amount }
        
        if sorted.count > 5 {
            let top5 = Array(sorted.prefix(5))
            let others = sorted.dropFirst(5)
            let otherAmount = others.reduce(0) { $0 + $1.amount }
            
            var result = top5
            result.append(ExpenseSummary(tag: "其他", amount: otherAmount, colorHex: "#888888"))
            return result
        }
        
        return sorted
    }
    
    func recentIncomeStats(transactions: [Transaction], days: Int) -> [ExpenseSummary] {
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        
        let recentIncomes = transactions.filter {
            $0.type == .income && $0.date >= startDate
        }
        
        var tagTotals: [String: (amount: Double, colorHex: String)] = [:]
        
        for tx in recentIncomes {
            let tagName = tx.tag?.name ?? "未分类"
            let color = tx.tag?.colorHex ?? "#34C759"
            
            if let existing = tagTotals[tagName] {
                tagTotals[tagName] = (existing.amount + tx.amount, existing.colorHex)
            } else {
                tagTotals[tagName] = (tx.amount, color)
            }
        }
        
        let sorted = tagTotals.map { ExpenseSummary(tag: $0.key, amount: $0.value.amount, colorHex: $0.value.colorHex) }
            .sorted { $0.amount > $1.amount }
        
        return sorted
    }
    
    func overallStats(transactions: [Transaction]) -> [IncomeExpenseSummary] {
        let income = transactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
        let expense = transactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        
        return [
            IncomeExpenseSummary(type: "收入", amount: income, colorHex: "#34C759"),
            IncomeExpenseSummary(type: "支出", amount: expense, colorHex: "#FF3B30")
        ]
    }
}
