import SwiftUI
import SwiftData

@Observable
class TransactionDraftManager {
    var isShowingToast = false
    var amount: Double = 0
    var message: String = ""
    var draftTask: Task<Void, Never>?
    
    private var pendingTransactions: [Transaction] = []
    private var pendingContext: ModelContext?
    
    func saveWithUndo(context: ModelContext, transaction: Transaction) {
        pendingTransactions.append(transaction)
        pendingContext = context
        
        amount = pendingTransactions.reduce(0.0) { $0 + $1.amount }
        let count = pendingTransactions.count
        message = count == 1 
            ? "已记账 ¥\(String(format: "%.2f", amount))" 
            : "已记账 \(count) 笔 ¥\(String(format: "%.2f", amount))"
        
        if !isShowingToast {
            withAnimation {
                isShowingToast = true
            }
            startAutoSaveTimer()
        }
    }
    
    private func startAutoSaveTimer() {
        draftTask?.cancel()
        draftTask = Task {
            do {
                try await Task.sleep(for: .seconds(3))
                if !Task.isCancelled {
                    await MainActor.run {
                        self.saveAllPending()
                    }
                }
            } catch { }
        }
    }
    
    private func saveAllPending() {
        guard let ctx = pendingContext else { return }
        for tx in pendingTransactions {
            ctx.insert(tx)
        }
        try? ctx.save()
        
        pendingTransactions.removeAll()
        pendingContext = nil
        
        withAnimation {
            self.isShowingToast = false
        }
    }
    
    func undo() {
        draftTask?.cancel()
        draftTask = nil
        
        let removedAmount = pendingTransactions.reduce(0) { $0 + $1.amount }
        pendingTransactions.removeAll()
        pendingContext = nil
        
        amount = 0
        message = ""
        
        withAnimation {
            isShowingToast = false
        }
    }
}
