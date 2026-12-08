import SwiftUI

struct SplashOverlayView: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground")
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image("SplashLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 164, height: 164)
                    .shadow(color: Color.black.opacity(0.08), radius: 14, x: 0, y: 6)

                VStack(spacing: 6) {
                    Text(AppConfig.appName)
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    Text("بوابة المتابعة الدراسية والتواصل")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }

                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: Color("AccentColor")))
                    .scaleEffect(1.1)
                    .padding(.top, 8)
            }
            .padding(32)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
