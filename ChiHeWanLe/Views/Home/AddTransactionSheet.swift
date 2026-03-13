import SwiftUI
import SwiftData

struct AddTransactionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(TransactionDraftManager.self) private var draftManager
    
    @State private var amountString = "0"
    @State private var type: TransactionType = .expense
    @State private var note = ""
    @Query private var tags: [Tag]
    @State private var selectedTag: Tag?
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button("取消") { dismiss() }
                    .foregroundColor(.secondary)
                Spacer()
                Picker("类型", selection: $type) {
                    Text("支出").tag(TransactionType.expense)
                    Text("收入").tag(TransactionType.income)
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
                Spacer()
                Button("确定") {
                    saveTransaction()
                }
                .fontWeight(.bold)
            }
            .padding()
            
            Spacer()
            
            // Amount
            HStack(spacing: 8) {
                Text(type == .income ? "+" : "-")
                    .foregroundColor(type == .income ? .green : .red)
                Text(amountString)
            }
            .font(.system(size: 64, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal)
            .padding(.bottom, 8)
            
            // Note
            TextField("点击添加备注...", text: $note)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
            
            // Tag selector (horizontal scroll)
            ScrollView(.horizontal, showsIndicators: false) {
                let filteredTags = tags.filter { $0.preferredType == nil || $0.preferredType == type }
                HStack(spacing: 16) {
                    ForEach(filteredTags) { tag in
                        VStack(spacing: 8) {
                            Text(tag.icon)
                                .font(.title)
                            Text(tag.name)
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                        .padding(.vertical, 12)
                        .frame(width: 70)
                        .background(
                            selectedTag == tag 
                            ? Color(tag.colorHex).opacity(0.3) 
                            : Color(.secondarySystemBackground)
                        )
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(selectedTag == tag ? Color(tag.colorHex) : Color.clear, lineWidth: 2)
                        )
                        .onTapGesture {
                            selectedTag = tag
                        }
                    }
                    
                    if tags.isEmpty {
                        Text("请先去设置页添加标签")
                            .foregroundColor(.secondary)
                            .padding()
                    }
                }
                .padding(.horizontal)
            }
            .frame(height: 100)
            .padding(.vertical, 16)
            
            // Calculator Keyboard
            CalculatorKeyboard(input: $amountString)
                .padding(.bottom, 30)
        }
        .onAppear {
            let filtered = tags.filter({ $0.preferredType == nil || $0.preferredType == type })
            if selectedTag == nil || !filtered.contains(where: { $0.id == selectedTag?.id }) {
                selectedTag = filtered.first
            }
        }
        .onChange(of: type) { _, newValue in
            let filtered = tags.filter({ $0.preferredType == nil || $0.preferredType == newValue })
            if let current = selectedTag, current.preferredType != nil && current.preferredType != newValue {
                selectedTag = filtered.first
            }
        }
    }
    
    private func saveTransaction() {
        var finalString = amountString
        while let last = finalString.last, "+-.".contains(last) { finalString.removeLast() }
        let exp = NSExpression(format: finalString)
        let amount = (exp.expressionValue(with: nil, context: nil) as? Double) ?? 0
        
        guard amount > 0 else { return }
        
        let transaction = Transaction(amount: amount, type: type, note: note, tag: selectedTag)
        draftManager.saveWithUndo(context: modelContext, transaction: transaction)
        dismiss()
    }
}
