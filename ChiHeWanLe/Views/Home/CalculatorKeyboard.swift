import SwiftUI

struct CalculatorKeyboard: View {
    @Binding var input: String
    
    let buttons: [[String]] = [
        ["7", "8", "9", "⌫"],
        ["4", "5", "6", "+"],
        ["1", "2", "3", "-"],
        [".", "0", "C", "="]
    ]
    
    var body: some View {
        VStack(spacing: 12) {
            ForEach(buttons, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { button in
                        Button(action: {
                            handleTap(button)
                        }) {
                            Text(button)
                                .font(.title)
                                .fontWeight(.medium)
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(buttonBackgroundColor(for: button))
                                .foregroundColor(buttonForegroundColor(for: button))
                                .cornerRadius(12)
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }
    
    private func buttonBackgroundColor(for key: String) -> Color {
        switch key {
        case "=", "+", "-":
            return Color.accentColor
        case "⌫", "C":
            return Color(.systemGray4)
        default:
            return Color(.secondarySystemBackground)
        }
    }
    
    private func buttonForegroundColor(for key: String) -> Color {
        switch key {
        case "=", "+", "-":
            return .white
        default:
            return .primary
        }
    }
    
    private func handleTap(_ key: String) {
        if key == "⌫" {
            if !input.isEmpty { input.removeLast() }
            if input.isEmpty { input = "0" }
        } else if key == "C" {
            input = "0"
        } else if key == "=" {
            evaluate()
        } else {
            if input == "0" && key != "." {
                input = key
            } else {
                input.append(key)
            }
        }
    }
    
    private func evaluate() {
        var exprString = input
        while let last = exprString.last, "+-.".contains(last) {
            exprString.removeLast()
        }
        guard !exprString.isEmpty else { return }
        let exp = NSExpression(format: exprString)
        if let result = exp.expressionValue(with: nil, context: nil) as? Double {
            let formatted = String(format: "%.2f", result)
            input = formatted.hasSuffix(".00") ? String(formatted.dropLast(3)) : formatted
        }
    }
}
