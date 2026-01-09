import SwiftUI

struct ContentView: View {
    
    @StateObject var dataManager = DataManager()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    
    var body: some View {
        ZStack {
            if !hasCompletedOnboarding {
                OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
            } else {
                MainView()
                    .environmentObject(dataManager)
                    .preferredColorScheme(.dark)
            }
        }
    }
}

#Preview {
    ContentView()
}
