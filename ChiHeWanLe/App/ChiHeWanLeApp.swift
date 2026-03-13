import SwiftUI
import SwiftData

@main
struct ChiHeWanLeApp: App {
    @State private var draftManager = TransactionDraftManager()
    @AppStorage("isDarkMode") private var isDarkMode = false
    
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Transaction.self,
            Tag.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            
            // Seed initial data
            let context = ModelContext(container)
            if let tagCount = try? context.fetchCount(FetchDescriptor<Tag>()), tagCount == 0 {
                let defaultTags = [
                    Tag(name: "餐饮", colorHex: "#FF9500", icon: "🍔", type: .expense),
                    Tag(name: "交通", colorHex: "#007AFF", icon: "🚌", type: .expense),
                    Tag(name: "购物", colorHex: "#FF2D55", icon: "🛒", type: .expense),
                    Tag(name: "娱乐", colorHex: "#AF52DE", icon: "🍿", type: .expense),
                    Tag(name: "生活", colorHex: "#34C759", icon: "🏠", type: .expense),
                    Tag(name: "工资", colorHex: "#34C759", icon: "💰", type: .income),
                    Tag(name: "投资", colorHex: "#007AFF", icon: "📈", type: .income)
                ]
                for tag in defaultTags {
                    context.insert(tag)
                }
                try? context.save()
            }
            
            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainContainerView()
                .environment(draftManager)
                .preferredColorScheme(isDarkMode ? .dark : .light)
        }
        .modelContainer(sharedModelContainer)
    }
}
