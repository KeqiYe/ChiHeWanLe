import SwiftUI
import SwiftData
import Charts

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    
    @State private var viewModel = HomeViewModel()
    @State private var statsDays: Int = 30
    @State private var expenseOrIncome: Int = 0
    
    var onAddTapped: () -> Void = {}
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    Text("概览")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.top, 40)
                    
                    overallSummaryCard
                    
                    breakdownCard
                }
                .padding(.bottom, 100)
            }
        }
    }
    
    var overallSummaryCard: some View {
        let totalIncome = transactions.filter { $0.type == .income }.reduce(0.0) { $0 + $1.amount }
        let totalExpense = transactions.filter { $0.type == .expense }.reduce(0.0) { $0 + $1.amount }
        let balance = totalIncome - totalExpense
        let overallStats = viewModel.overallStats(transactions: transactions)
        
        return VStack(alignment: .leading, spacing: 16) {
            Text("总收支")
                .font(.headline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 16) {
                ZStack {
                    if overallStats.isEmpty || overallStats.allSatisfy({ $0.amount == 0 }) {
                        Image(systemName: "chart.pie")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                    } else {
                        Chart(overallStats) { stat in
                            SectorMark(
                                angle: .value("Amount", stat.amount == 0 ? 0.001 : stat.amount),
                                innerRadius: .ratio(0.6),
                                angularInset: 2.0
                            )
                            .cornerRadius(4)
                            .foregroundStyle(Color(stat.colorHex))
                        }
                    }
                }
                .frame(width: 100, height: 100)
                
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("收入")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("¥\(Int(totalIncome))")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    HStack {
                        Text("支出")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("¥\(Int(totalExpense))")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    Divider()
                    HStack {
                        Text("结余")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Spacer()
                        Text("¥\(Int(balance))")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(24)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(24)
        .padding(.horizontal)
    }
    
    var breakdownCard: some View {
        let isExpense = expenseOrIncome == 0
        let recentStats = isExpense 
            ? viewModel.recentExpenseStats(transactions: transactions, days: statsDays)
            : viewModel.recentIncomeStats(transactions: transactions, days: statsDays)
        
        let total = recentStats.reduce(0.0) { $0 + $1.amount }
        
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("近")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Picker("天数", selection: $statsDays) {
                    Text("7天").tag(7)
                    Text("14天").tag(14)
                    Text("30天").tag(30)
                    Text("60天").tag(60)
                    Text("90天").tag(90)
                }
                .pickerStyle(.menu)
                .frame(width: 80)
                
                Picker("类型", selection: $expenseOrIncome) {
                    Text("支出").tag(0)
                    Text("收入").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 120)
                
                Spacer()
                
                Text("¥\(Int(total))")
                    .font(.headline)
            }
            
            if recentStats.isEmpty {
                VStack {
                    Image(systemName: "tray")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("近期无\(isExpense ? "支出" : "收入")")
                        .foregroundColor(.secondary)
                }
                .frame(height: 200)
            } else {
                VStack(spacing: 10) {
                    ForEach(recentStats) { stat in
                        HStack {
                            Text(stat.tag)
                                .font(.subheadline)
                            Spacer()
                            Text("¥\(Int(stat.amount))")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            GeometryReader { geometry in
                                Rectangle()
                                    .fill(Color(stat.colorHex))
                                    .frame(width: geometry.size.width * CGFloat(stat.amount / recentStats[0].amount), height: 10)
                                    .cornerRadius(5)
                            }
                            .frame(width: 80, height: 10)
                        }
                    }
                }
            }
        }
        .padding(24)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(24)
        .padding(.horizontal)
    }
}
