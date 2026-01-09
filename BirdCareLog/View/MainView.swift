import SwiftUI

struct MainView: View {
    @EnvironmentObject var dataManager: DataManager
    
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house")
                }
            
            BirdsView()
                .tabItem {
                    Label("Birds", systemImage: "bird")
                }
            
            TreatmentView()
                .tabItem {
                    Label("Treatment", systemImage: "pills")
                }
            
            StatisticsView()
                .tabItem {
                    Label("Statistics", systemImage: "chart.bar")
                }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
        .accentColor(.goldenYellow)
        .background(Color.emeraldDark)
    }
}

#Preview {
    MainView()
}
