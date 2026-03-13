import Foundation
import SwiftData
import SwiftUI

struct ChartDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let amount: Double
    let label: String
}

@Observable
class TrendViewModel {
    var selectedTagIds: Set<UUID> = []
    
    func balancePoints(transactions: [Transaction]) -> [ChartDataPoint] {
        let calendar = Calendar.current
        let sorted = transactions.sorted { $0.date < $1.date }
        
        var currentBalance: Double = 0
        var points: [ChartDataPoint] = []
        
        // Group by day for cleaner line
        let grouped = Dictionary(grouping: sorted) { calendar.startOfDay(for: $0.date) }
        let sortedDates = grouped.keys.sorted()
        
        for date in sortedDates {
            let dayTxs = grouped[date] ?? []
            for tx in dayTxs {
                if tx.type == .income {
                    currentBalance += tx.amount
                } else {
                    currentBalance -= tx.amount
                }
            }
            points.append(ChartDataPoint(date: date, amount: currentBalance, label: "结余"))
        }
        return points
    }
    
    func expensePoints(transactions: [Transaction]) -> [ChartDataPoint] {
        let calendar = Calendar.current
        let expenses = transactions.filter { $0.type == .expense }
        let grouped = Dictionary(grouping: expenses) { calendar.startOfDay(for: $0.date) }
        return grouped.map { date, txs in
            ChartDataPoint(date: date, amount: txs.reduce(0) { $0 + $1.amount }, label: "总支出")
        }.sorted { $0.date < $1.date }
    }
    
    func incomePoints(transactions: [Transaction]) -> [ChartDataPoint] {
        let calendar = Calendar.current
        let incomes = transactions.filter { $0.type == .income }
        let grouped = Dictionary(grouping: incomes) { calendar.startOfDay(for: $0.date) }
        return grouped.map { date, txs in
            ChartDataPoint(date: date, amount: txs.reduce(0) { $0 + $1.amount }, label: "总收入")
        }.sorted { $0.date < $1.date }
    }
    
    func pointsForSelectedTags(transactions: [Transaction], tags: [Tag]) -> [ChartDataPoint] {
        let calendar = Calendar.current
        var result: [ChartDataPoint] = []
        
        let filteredTags = tags.filter { selectedTagIds.contains($0.id) }
        
        for tag in filteredTags {
            let tagTxs = transactions.filter { $0.tag?.id == tag.id }
            let grouped = Dictionary(grouping: tagTxs) { calendar.startOfDay(for: $0.date) }
            let points = grouped.map { date, txs in
                ChartDataPoint(date: date, amount: txs.reduce(0) { $0 + $1.amount }, label: tag.name)
            }
            result.append(contentsOf: points)
        }
        
        return result.sorted { $0.date < $1.date }
    }
}
