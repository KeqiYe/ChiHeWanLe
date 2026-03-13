import SwiftUI
import Charts
import SwiftData

enum TimeInterval: String, CaseIterable {
    case day = "天"
    case week = "周"
    case month = "月"
    case year = "年"
}

struct TrendView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .forward) private var transactions: [Transaction]
    @Query private var tags: [Tag]
    
    @State private var viewModel = TrendViewModel()
    @State private var selectedSegment = 0
    @State private var dateRangeStart: Date = Calendar.current.date(byAdding: .day, value: -13, to: Date())!
    @State private var dateRangeEnd: Date = Date()
    @State private var timeInterval: TimeInterval = .day
    @State private var selectedDataPoint: ChartDataPoint?
    
    private let segments = ["支出", "收入", "结余"]
    
    private var dayCount: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: dateRangeStart, to: dateRangeEnd).day ?? 14
        return days + 1
    }
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    Text("趋势")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.top, 40)
                    
                    Picker("类型", selection: $selectedSegment) {
                        ForEach(0..<segments.count, id: \.self) { index in
                            Text(segments[index]).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    healthStyleChart
                    
                    if let point = selectedDataPoint {
                        selectedPointDetail(point)
                    }
                }
                .padding(.bottom, 100)
            }
        }
    }
    
    var healthStyleChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(segments[selectedSegment] + "趋势")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(dayCount)\(timeInterval.rawValue)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            let points = chartDataPoints
            
            if points.isEmpty || points.allSatisfy({ $0.amount == 0 }) {
                VStack {
                    Image(systemName: "chart.bar")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("暂无数据")
                        .foregroundColor(.secondary)
                }
                .frame(height: 220)
            } else {
                Chart(points) { point in
                    BarMark(
                        x: .value("日期", point.date, unit: xAxisUnit),
                        y: .value("金额", point.amount)
                    )
                    .foregroundStyle(barColor(for: point.amount))
                    .cornerRadius(4)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: xAxisStride, count: 1)) { value in
                        AxisValueLabel(format: xAxisFormat)
                            .font(.caption2)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text("¥\(Int(v))")
                                    .font(.caption2)
                            }
                        }
                    }
                }
                .frame(height: 220)
                .chartOverlay { _ in
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                }
                .simultaneousGesture(
                    MagnificationGesture()
                        .onChanged { value in
                            let calendar = Calendar.current
                            let currentDays = dayCount
                            let newDays = Int(Double(currentDays) / value)
                            let clampedDays = max(7, min(365, newDays))
                            
                            if abs(clampedDays - currentDays) > 1 {
                                let now = Date()
                                if let newStart = calendar.date(byAdding: .day, value: -(clampedDays - 1), to: now) {
                                    dateRangeStart = newStart
                                    dateRangeEnd = now
                                    updateTimeInterval()
                                }
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture()
                        .onChanged { value in
                            let translation = value.translation.width
                            if abs(translation) > 5 {
                                let calendar = Calendar.current
                                let daysToShift = Int(translation / 10)
                                if let newStart = calendar.date(byAdding: .day, value: -daysToShift, to: dateRangeStart),
                                   let newEnd = calendar.date(byAdding: .day, value: -daysToShift, to: dateRangeEnd) {
                                    if newStart <= Date() {
                                        dateRangeStart = newStart
                                        dateRangeEnd = newEnd
                                        updateTimeInterval()
                                    }
                                }
                            }
                        }
                )
            }
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(24)
        .padding(.horizontal)
    }
    
    private var xAxisUnit: Calendar.Component {
        switch timeInterval {
        case .day: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }
    
    private var xAxisStride: Calendar.Component {
        switch timeInterval {
        case .day: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }
    
    private var xAxisFormat: Date.FormatStyle {
        switch timeInterval {
        case .day: return .dateTime.day().weekday(.narrow)
        case .week: return .dateTime.day().month(.abbreviated)
        case .month: return .dateTime.month(.abbreviated)
        case .year: return .dateTime.year()
        }
    }
    
    private func updateTimeInterval() {
        let days = dayCount
        if days <= 14 {
            timeInterval = .day
        } else if days <= 60 {
            timeInterval = .week
        } else if days <= 365 {
            timeInterval = .month
        } else {
            timeInterval = .year
        }
    }
    
    var chartDataPoints: [ChartDataPoint] {
        let calendar = Calendar.current
        let now = dateRangeEnd
        let start = dateRangeStart
        
        updateTimeInterval()
        
        let filtered: [ChartDataPoint]
        
        switch selectedSegment {
        case 0:
            filtered = viewModel.expensePoints(transactions: transactions)
        case 1:
            filtered = viewModel.incomePoints(transactions: transactions)
        default:
            filtered = viewModel.balancePoints(transactions: transactions)
        }
        
        var result: [ChartDataPoint] = []
        
        switch timeInterval {
        case .day:
            var currentDate = start
            while currentDate <= now {
                let dayStart = calendar.startOfDay(for: currentDate)
                let amount = filtered.first { calendar.isDate($0.date, inSameDayAs: dayStart) }?.amount ?? 0
                result.append(ChartDataPoint(date: dayStart, amount: amount, label: segments[selectedSegment]))
                currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? now
            }
        case .week:
            var currentDate = start
            while currentDate <= now {
                let weekEnd = calendar.date(byAdding: .day, value: 6, to: currentDate) ?? currentDate
                let weekFiltered = filtered.filter { $0.date >= currentDate && $0.date <= min(weekEnd, now) }
                let amount = weekFiltered.reduce(0) { $0 + $1.amount }
                result.append(ChartDataPoint(date: currentDate, amount: amount, label: segments[selectedSegment]))
                currentDate = calendar.date(byAdding: .weekOfYear, value: 1, to: currentDate) ?? now
            }
        case .month:
            var currentDate = start
            while currentDate <= now {
                let monthEnd = calendar.date(byAdding: .month, value: 1, to: currentDate)?.addingTimeInterval(-1) ?? currentDate
                let monthFiltered = filtered.filter { $0.date >= currentDate && $0.date <= min(monthEnd, now) }
                let amount = monthFiltered.reduce(0) { $0 + $1.amount }
                result.append(ChartDataPoint(date: currentDate, amount: amount, label: segments[selectedSegment]))
                currentDate = calendar.date(byAdding: .month, value: 1, to: currentDate) ?? now
            }
        case .year:
            var currentDate = start
            while currentDate <= now {
                let yearEnd = calendar.date(byAdding: .year, value: 1, to: currentDate)?.addingTimeInterval(-1) ?? currentDate
                let yearFiltered = filtered.filter { $0.date >= currentDate && $0.date <= min(yearEnd, now) }
                let amount = yearFiltered.reduce(0) { $0 + $1.amount }
                result.append(ChartDataPoint(date: currentDate, amount: amount, label: segments[selectedSegment]))
                currentDate = calendar.date(byAdding: .year, value: 1, to: currentDate) ?? now
            }
        }
        
        return result
    }
    
    func selectedPointDetail(_ point: ChartDataPoint) -> some View {
        let calendar = Calendar.current
        let rangeStart: Date
        let rangeEnd: Date
        
        switch timeInterval {
        case .day:
            rangeStart = calendar.startOfDay(for: point.date)
            rangeEnd = calendar.date(byAdding: .day, value: 1, to: rangeStart)?.addingTimeInterval(-1) ?? rangeStart
        case .week:
            rangeStart = point.date
            rangeEnd = calendar.date(byAdding: .day, value: 6, to: rangeStart) ?? rangeStart
        case .month:
            rangeStart = point.date
            rangeEnd = calendar.date(byAdding: .month, value: 1, to: rangeStart)?.addingTimeInterval(-1) ?? rangeStart
        case .year:
            rangeStart = point.date
            rangeEnd = calendar.date(byAdding: .year, value: 1, to: rangeStart)?.addingTimeInterval(-1) ?? rangeStart
        }
        
        let rangeTransactions = transactions.filter { $0.date >= rangeStart && $0.date <= rangeEnd }
        let expense = rangeTransactions.filter { $0.type == .expense }.reduce(0.0) { $0 + $1.amount }
        let income = rangeTransactions.filter { $0.type == .income }.reduce(0.0) { $0 + $1.amount }
        let dailyBalance = income - expense
        
        let beforeRangeStart = calendar.date(byAdding: timeInterval == .day ? .day : (timeInterval == .week ? .weekOfYear : (timeInterval == .month ? .month : .year)), value: -1, to: rangeStart) ?? rangeStart
        let beforeTransactions = transactions.filter { $0.date >= beforeRangeStart && $0.date < rangeStart }
        let beforeIncome = beforeTransactions.filter { $0.type == .income }.reduce(0.0) { $0 + $1.amount }
        let beforeExpense = beforeTransactions.filter { $0.type == .expense }.reduce(0.0) { $0 + $1.amount }
        let cumulativeBalance = beforeIncome - beforeExpense + dailyBalance
        
        let dateFormatter = DateFormatter()
        switch timeInterval {
        case .day:
            dateFormatter.dateFormat = "M月d日 EEEE"
        case .week:
            dateFormatter.dateFormat = "M月d日"
        case .month:
            dateFormatter.dateFormat = "yyyy年M月"
        case .year:
            dateFormatter.dateFormat = "yyyy年"
        }
        
        return VStack(alignment: .leading, spacing: 16) {
            Text(dateFormatter.string(from: point.date))
                .font(.headline)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                VStack(spacing: 4) {
                    Text("收入")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("¥\(Int(income))")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                
                VStack(spacing: 4) {
                    Text("支出")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("¥\(Int(expense))")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                
                VStack(spacing: 4) {
                    Text("结余")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("¥\(Int(dailyBalance))")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                
                VStack(spacing: 4) {
                    Text("累计结余")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("¥\(Int(cumulativeBalance))")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(24)
        .padding(.horizontal)
    }
    
    func barColor(for amount: Double) -> Color {
        switch selectedSegment {
        case 0: return amount > 0 ? .red : .gray.opacity(0.3)
        case 1: return amount > 0 ? .green : .gray.opacity(0.3)
        default: return amount >= 0 ? .blue : .orange
        }
    }
}
