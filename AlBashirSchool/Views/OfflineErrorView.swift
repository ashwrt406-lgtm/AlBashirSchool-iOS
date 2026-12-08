import SwiftUI

struct OfflineErrorView: View {
    let message: String
    let isConnected: Bool
    let onRetry: () -> Void

    var body: some View {
        ZStack {
            Color("LaunchBackground")
                .ignoresSafeArea()

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .fill(Color("AccentColor").opacity(0.12))
                        .frame(width: 92, height: 92)

                    Image(systemName: isConnected ? "exclamationmark.icloud.fill" : "wifi.slash")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundColor(Color("AccentColor"))
                }

                VStack(spacing: 10) {
                    Text(isConnected ? "تعذر تحميل الصفحة" : "لا يوجد اتصال بالإنترنت")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    Text(message)
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 12)
                }

                Button(action: onRetry) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .semibold))
                        Text("إعادة المحاولة")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: 240)
                    .padding(.vertical, 14)
                    .background(Color("AccentColor"))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: Color("AccentColor").opacity(0.25), radius: 8, x: 0, y: 4)
                }
                .padding(.top, 4)

                if !isConnected {
                    HStack(spacing: 6) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("سيتم إعادة التحميل تلقائياً عند عودة الشبكة")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(28)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
