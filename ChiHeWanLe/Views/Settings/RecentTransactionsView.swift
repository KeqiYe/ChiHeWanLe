import SwiftUI
import SwiftData

struct RecentTransactionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var lastTransactions: [Transaction]
    
    @State private var editingTransaction: Transaction?
    
    // Take only first 10
    var recentTen: [Transaction] {
        Array(lastTransactions.prefix(10))
    }
    
    var body: some View {
        List {
            Section(header: Text("最近 10 条记录")) {
                if recentTen.isEmpty {
                    Text("暂无记录").foregroundColor(.secondary)
                }
                ForEach(recentTen) { tx in
                    Button {
                        editingTransaction = tx
                    } label: {
                        HStack {
                            Text(tx.tag?.icon ?? "❓")
                                .font(.title3)
                                .padding(8)
                                .background(Color(tx.tag?.colorHex ?? "#999999").opacity(0.1))
                                .clipShape(Circle())
                            
                            VStack(alignment: .leading) {
                                Text(tx.tag?.name ?? "未分类")
                                    .fontWeight(.medium)
                                Text(tx.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Text("\(tx.type == .income ? "+" : "-")¥\(String(format: "%.2f", tx.amount))")
                                .font(.body.monospacedDigit())
                                .foregroundColor(tx.type == .income ? .green : .primary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        modelContext.delete(recentTen[index])
                    }
                }
            }
        }
        .navigationTitle("最近记账")
        .sheet(item: $editingTransaction) { tx in
            EditTransactionSheet(transaction: tx)
        }
    }
}

struct EditTransactionSheet: View {
    @Bindable var transaction: Transaction
    @Environment(\.dismiss) private var dismiss
    @Query private var tags: [Tag]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    HStack {
                        Text("金额")
                        Spacer()
                        TextField("金额", value: $transaction.amount, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    Picker("类型", selection: $transaction.type) {
                        Text("支出").tag(TransactionType.expense)
                        Text("收入").tag(TransactionType.income)
                    }
                    
                    DatePicker("日期", selection: $transaction.date)
                }
                
                Section("标签与备注") {
                    Picker("标签", selection: $transaction.tag) {
                        Text("无").tag(nil as Tag?)
                        ForEach(tags) { tag in
                            Text("\(tag.icon) \(tag.name)").tag(tag as Tag?)
                        }
                    }
                    
                    TextField("备注", text: $transaction.note)
                }
            }
            .navigationTitle("编辑记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
