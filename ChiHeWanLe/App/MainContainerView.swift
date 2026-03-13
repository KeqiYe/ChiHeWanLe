import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home = "概览"
    case trend = "趋势"
    case settings = "设置"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .home: return "chart.pie"
        case .trend: return "chart.bar"
        case .settings: return "gearshape"
        }
    }
}

struct MainContainerView: View {
    @State private var selectedTab: AppTab = .home
    @Environment(TransactionDraftManager.self) private var draftManager
    @State private var isShowingAddSheet = false
    
    var body: some View {
        NavigationSplitView {
            List(AppTab.allCases, selection: $selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 250)
        } detail: {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    switch selectedTab {
                    case .home:
                        HomeView(onAddTapped: { isShowingAddSheet = true })
                    case .trend:
                        TrendView()
                    case .settings:
                        SettingsView()
                    }
                }
                
                if draftManager.isShowingToast {
                    ToastView(message: draftManager.message) {
                        draftManager.undo()
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isShowingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                    .help("添加记账")
                }
            }
        }
        .sheet(isPresented: $isShowingAddSheet) {
            AddTransactionSheet()
        }
        .frame(minWidth: 800, minHeight: 600)
    }
}
