import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var tags: [Tag]
    
    @AppStorage("isDarkMode") private var isDarkMode = false
    
    @State private var showingAddTag = false
    @State private var tagToDelete: Tag?
    @State private var showingDeleteAlert = false
    @State private var showingTransferSheet = false
    @State private var showingRenameSheet = false
    @State private var selectedTargetTag: Tag?
    @State private var tagToRename: Tag?
    @State private var showingNewTagSheet = false
    
    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("数据管理")) {
                    NavigationLink(destination: AllTransactionsView()) {
                        Label("全部记账", systemImage: "list.bullet.rectangle")
                    }
                    
                    Button(action: {
                        MockDataService.seedData(modelContext: modelContext)
                    }) {
                        Label("注入 30 天模拟数据", systemImage: "testtube.2")
                            .foregroundColor(.orange)
                    }
                }
                
                Section(header: Text("标签管理")) {
                    ForEach(tags) { tag in
                        HStack {
                            Text(tag.icon)
                            Text(tag.name)
                            if let txCount = tag.transactions?.count, txCount > 0 {
                                Text("\(txCount)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Circle()
                                .fill(Color(tag.colorHex))
                                .frame(width: 12, height: 12)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                tagToDelete = tag
                                if let txCount = tag.transactions?.count, txCount > 0 {
                                    showingDeleteAlert = true
                                } else {
                                    deleteTagDirectly(tag)
                                }
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                tagToRename = tag
                                showingRenameSheet = true
                            } label: {
                                Label("重命名", systemImage: "pencil")
                            }
                            .tint(.blue)
                        }
                    }
                    
                    Button(action: { showingAddTag = true }) {
                        Label("添加新标签", systemImage: "plus.circle")
                    }
                }
                
                Section(header: Text("外观")) {
                    Toggle(isOn: $isDarkMode) {
                        Label("深色模式", systemImage: "moon.fill")
                    }
                }
            }
            .navigationTitle("设置")
            .sheet(isPresented: $showingAddTag) {
                TagCreationSheet()
            }
            .alert("删除标签", isPresented: $showingDeleteAlert) {
                Button("转移到其他标签") {
                    selectedTargetTag = nil
                    showingTransferSheet = true
                }
                Button("删除关联数据", role: .destructive) {
                    if let tag = tagToDelete {
                        deleteTagWithData(tag)
                    }
                }
                Button("取消", role: .cancel) {
                    tagToDelete = nil
                }
            } message: {
                if let tag = tagToDelete, let count = tag.transactions?.count, count > 0 {
                    Text("「\(tag.name)」关联了 \(count) 笔记账，请选择处理方式：")
                }
            }
            .sheet(isPresented: $showingTransferSheet) {
                if let tag = tagToDelete {
                    TransferTagSheet(sourceTag: tag, availableTags: tags.filter { $0.id != tag.id })
                }
            }
            .sheet(isPresented: $showingRenameSheet) {
                if let tag = tagToRename {
                    RenameTagSheet(tag: tag)
                }
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }
    
    private func deleteTagDirectly(_ tag: Tag) {
        modelContext.delete(tag)
    }
    
    private func deleteTagWithData(_ tag: Tag) {
        if let transactions = tag.transactions {
            for tx in transactions {
                tx.tag = nil
            }
        }
        modelContext.delete(tag)
    }
}

struct AllTransactionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var tags: [Tag]
    
    @State private var searchText = ""
    @State private var selectedTagFilter: Tag?
    @State private var dateRangeStart: Date = Calendar.current.date(byAdding: .year, value: -1, to: Date())!
    @State private var dateRangeEnd: Date = Date()
    @State private var sortByAmountAsc = false
    @State private var editingTransaction: Transaction?
    @State private var showDateFilter = false
    @State private var showTagFilter = false
    
    var filteredTransactions: [Transaction] {
        var result = transactions
        
        if !searchText.isEmpty {
            result = result.filter { $0.note.localizedCaseInsensitiveContains(searchText) || ($0.tag?.name.localizedCaseInsensitiveContains(searchText) ?? false) }
        }
        
        if let tag = selectedTagFilter {
            result = result.filter { $0.tag?.id == tag.id }
        }
        
        result = result.filter { $0.date >= dateRangeStart && $0.date <= dateRangeEnd }
        
        result.sort { sortByAmountAsc ? $0.amount < $1.amount : $0.amount > $1.amount }
        
        return result
    }
    
    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("搜索备注或标签", text: $searchText)
                }
                
                Button {
                    showTagFilter.toggle()
                } label: {
                    HStack {
                        Image(systemName: "tag")
                            .foregroundColor(.secondary)
                        Text(selectedTagFilter?.name ?? "全部标签")
                            .foregroundColor(selectedTagFilter == nil ? .secondary : .primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Button {
                    showDateFilter.toggle()
                } label: {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(.secondary)
                        Text(formattedDateRange)
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Button {
                    sortByAmountAsc.toggle()
                } label: {
                    HStack {
                        Image(systemName: "arrow.up.arrow.down")
                            .foregroundColor(.secondary)
                        Text(sortByAmountAsc ? "金额从低到高" : "金额从高到低")
                            .foregroundColor(.primary)
                    }
                }
            }
            
            Section(header: Text("共 \(filteredTransactions.count) 条")) {
                if filteredTransactions.isEmpty {
                    Text("暂无数据")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(filteredTransactions) { tx in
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
                                    if !tx.note.isEmpty {
                                        Text(tx.note)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                
                                Spacer()
                                
                                Text("\(tx.type == .income ? "+" : "-")¥\(Int(tx.amount))")
                                    .font(.body.monospacedDigit())
                                    .foregroundColor(tx.type == .income ? .green : .red)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            modelContext.delete(filteredTransactions[index])
                        }
                    }
                }
            }
        }
        .navigationTitle("全部记账")
        .sheet(item: $editingTransaction) { tx in
            EditTransactionSheet(transaction: tx)
        }
        .sheet(isPresented: $showTagFilter) {
            TagFilterSheet(tags: tags, selectedTag: $selectedTagFilter)
        }
        .sheet(isPresented: $showDateFilter) {
            DateFilterSheet(startDate: $dateRangeStart, endDate: $dateRangeEnd)
        }
    }
    
    var formattedDateRange: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return "\(formatter.string(from: dateRangeStart)) - \(formatter.string(from: dateRangeEnd))"
    }
}

struct TagFilterSheet: View {
    let tags: [Tag]
    @Binding var selectedTag: Tag?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Button {
                    selectedTag = nil
                    dismiss()
                } label: {
                    HStack {
                        Text("全部标签")
                            .foregroundColor(.primary)
                        Spacer()
                        if selectedTag == nil {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accentColor)
                        }
                    }
                }
                
                ForEach(tags) { tag in
                    Button {
                        selectedTag = tag
                        dismiss()
                    } label: {
                        HStack {
                            Text(tag.icon)
                            Text(tag.name)
                            Spacer()
                            if selectedTag?.id == tag.id {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                    }
                }
            }
            .navigationTitle("选择标签")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}

struct DateFilterSheet: View {
    @Binding var startDate: Date
    @Binding var endDate: Date
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                DatePicker("开始日期", selection: $startDate, displayedComponents: .date)
                DatePicker("结束日期", selection: $endDate, displayedComponents: .date)
                
                HStack {
                    Button("最近7天") {
                        endDate = Date()
                        startDate = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
                    }
                    Button("最近30天") {
                        endDate = Date()
                        startDate = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
                    }
                    Button("最近90天") {
                        endDate = Date()
                        startDate = Calendar.current.date(byAdding: .day, value: -90, to: Date())!
                    }
                }
                .foregroundColor(.accentColor)
                
                Button("今年") {
                    endDate = Date()
                    startDate = Calendar.current.date(from: Calendar.current.dateComponents([.year], from: Date()))!
                }
                .foregroundColor(.accentColor)
            }
            .navigationTitle("时间区间")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

struct TransferTagSheet: View {
    let sourceTag: Tag
    let availableTags: [Tag]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTag: Tag?
    @State private var showingNewTag = false
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    if availableTags.isEmpty {
                        Text("没有其他现有标签")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(availableTags) { tag in
                            Button {
                                selectedTag = tag
                            } label: {
                                HStack {
                                    Text(tag.icon)
                                    Text(tag.name)
                                    Spacer()
                                    if selectedTag?.id == tag.id {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.accentColor)
                                    }
                                }
                            }
                        }
                    }
                } header: {
                    Text("选择目标标签")
                }
                
                Section {
                    Button {
                        showingNewTag = true
                    } label: {
                        Label("新建标签作为目标", systemImage: "plus.circle")
                    }
                } footer: {
                    if let count = sourceTag.transactions?.count {
                        Text("将转移 \(count) 笔记账")
                    }
                }
            }
            .navigationTitle("转移数据")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确认") {
                        transferData()
                    }
                    .disabled(selectedTag == nil && !showingNewTag)
                }
            }
            .sheet(isPresented: $showingNewTag) {
                NewTagForTransferSheet { newTag in
                    selectedTag = newTag
                    transferData()
                }
            }
        }
    }
    
    private func transferData() {
        guard let target = selectedTag, let transactions = sourceTag.transactions else { return }
        for tx in transactions {
            tx.tag = target
        }
        modelContext.delete(sourceTag)
        dismiss()
    }
}

struct NewTagForTransferSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var icon = "📦"
    @State private var color = Color.blue
    let onCreate: (Tag) -> Void
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("标签名称", text: $name)
                TextField("图标 (Emoji)", text: $icon)
                ColorPicker("颜色", selection: $color)
            }
            .navigationTitle("新建标签")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("创建") {
                        let hex = colorToHex(color)
                        let newTag = Tag(name: name, colorHex: hex, icon: icon)
                        modelContext.insert(newTag)
                        onCreate(newTag)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
    
    func colorToHex(_ color: Color) -> String {
        let uiColor = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}

struct RenameTagSheet: View {
    let tag: Tag
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var icon: String = ""
    @State private var color: Color = .blue
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("标签名称", text: $name)
                TextField("图标 (Emoji)", text: $icon)
                ColorPicker("颜色", selection: $color)
            }
            .navigationTitle("重命名标签")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveChanges()
                    }
                    .disabled(name.isEmpty)
                }
            }
            .onAppear {
                name = tag.name
                icon = tag.icon
                color = Color(tag.colorHex)
            }
        }
    }
    
    private func saveChanges() {
        tag.name = name
        tag.icon = icon
        let uiColor = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        tag.colorHex = String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
        dismiss()
    }
}

struct TagCreationSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var icon = "📦"
    @State private var color = Color.blue
    @State private var selectedType: TransactionType? = nil
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("标签名称", text: $name)
                TextField("图标 (Emoji)", text: $icon)
                ColorPicker("颜色", selection: $color)
                Picker("适用类型", selection: $selectedType) {
                    Text("不限").tag(nil as TransactionType?)
                    Text("仅支出").tag(TransactionType.expense as TransactionType?)
                    Text("仅收入").tag(TransactionType.income as TransactionType?)
                }
            }
            .navigationTitle("新建标签")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        let hex = colorToHex(color)
                        let newTag = Tag(name: name, colorHex: hex, icon: icon, type: selectedType)
                        modelContext.insert(newTag)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
    
    func colorToHex(_ color: Color) -> String {
        let uiColor = UIColor(color)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
