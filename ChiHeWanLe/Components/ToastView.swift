import SwiftUI

struct ToastView: View {
    let message: String
    let onUndo: () -> Void
    
    var body: some View {
        HStack {
            Text(message)
                .foregroundColor(.white)
                .font(.subheadline)
            Spacer()
            Button(action: onUndo) {
                Text("撤销")
                    .foregroundColor(.orange)
                    .fontWeight(.bold)
                    .font(.subheadline)
            }
        }
        .padding()
        .background(Color(.darkGray))
        .cornerRadius(12)
        .padding(.horizontal, 24)
        .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 4)
    }
}
