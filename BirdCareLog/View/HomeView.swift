import SwiftUI
import WebKit

struct HomeView: View {
    @EnvironmentObject var dataManager: DataManager
    @State private var pulsing = false
    @State private var particleAnimation = false
    @State var showAddBird = false
    
    var remindersToday: [TreatmentRecord] {
        dataManager.appData.treatments.filter { Calendar.current.isDateInToday($0.startDate) }
    }
    
    var healthSummary: (healthy: Int, observing: Int, sick: Int) {
        let healthy = dataManager.appData.birds.filter { $0.healthStatus == .healthy }.count
        let observing = dataManager.appData.birds.filter { $0.healthStatus == .underObservation }.count
        let sick = dataManager.appData.birds.filter { $0.healthStatus == .sick }.count
        return (healthy, observing, sick)
    }
    
    var overallStatus: HealthStatus {
        let total = dataManager.appData.birds.count
        if total == 0 { return .healthy }
        if healthSummary.sick > 0 { return .sick }
        if healthSummary.observing > 0 { return .underObservation }
        return .healthy
    }
    
    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good Morning" }
        else if hour < 18 { return "Good Afternoon" }
        else { return "Good Evening" }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.gradientBackground
                    .ignoresSafeArea()
                
                // Subtle particle background for beauty
                ParticleBackground(isAnimating: $particleAnimation)
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Greeting with glassy effect
                        GlassyCard {
                            VStack {
                                Text("\(greeting), Caretaker!")
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .foregroundColor(.goldenYellow)
                                
                                Text(overallStatus == .healthy ? "Your flock is thriving 🕊️" : "Attention needed in the flock")
                                    .font(.subheadline)
                                    .foregroundColor(.softBeige.opacity(0.9))
                            }
                            .padding()
                        }
                        
                        // Reminders section
                        GlassyCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Today's Reminders")
                                    .font(.title3.bold())
                                    .foregroundColor(.softBeige)
                                
                                if remindersToday.isEmpty {
                                    EmptyStateView(title: "All Clear Today", subtitle: "No reminders scheduled", imageName: "bell.slash.fill")
                                        .frame(maxWidth: .infinity)
                                } else {
                                    ReminderList(reminders: remindersToday)
                                }
                            }
                            .padding()
                        }
                        
                        // Health Indicators
                        GlassyCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Flock Health Overview")
                                    .font(.title3.bold())
                                    .foregroundColor(.softBeige)
                                
                                HealthIndicators(summary: healthSummary, status: overallStatus)
                                    .scaleEffect(pulsing ? 1.02 : 1.0)
                                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: pulsing)
                            }
                            .padding()
                        }
                        .onAppear { pulsing = true }
                        
                        // Quick Add Button with hover effect
                        Button(action: {
                            // Quick add event (open modal or something)
                            showAddBird = true
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 28))
                                Text("Quick Add Event")
                                    .font(.headline)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.highlightGradient)
                            .foregroundColor(.emeraldDark)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(color: .goldenYellow.opacity(0.4), radius: 8)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .scaleEffect(particleAnimation ? 1.05 : 1.0)
                        .animation(.spring(response: 0.3), value: particleAnimation)
                    }
                    .padding()
                }
            }
            .navigationBarHidden(true)
            .onAppear { particleAnimation = true }
            .sheet(isPresented: $showAddBird) {
                AddBirdView()
            }
        }
    }
}

struct BirdWebContainer: UIViewRepresentable {
    let linkUrl: URL
    
    @StateObject private var webSupervisor = BirdWebSupervisor()
    
    func makeCoordinator() -> BirdNavController {
        BirdNavController(supervisor: webSupervisor)
    }
    
    func makeUIView(context: Context) -> WKWebView {
        webSupervisor.prepareMainBrowser()
        webSupervisor.mainBrowser.uiDelegate = context.coordinator
        webSupervisor.mainBrowser.navigationDelegate = context.coordinator
        
        webSupervisor.cookieProcessor.retrieveAndApplyCookies()
        webSupervisor.mainBrowser.load(URLRequest(url: linkUrl))
        
        return webSupervisor.mainBrowser
    }
    
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ReminderList: View {
    let reminders: [TreatmentRecord]
    @State private var opacity: Double = 0.0
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Today's Reminders")
                .font(.title2)
                .foregroundColor(.softBeige)
            
            ForEach(reminders) { reminder in
                HStack {
                    Image(systemName: reminder.category.icon)
                        .foregroundColor(reminder.category.color)
                        .shadow(color: reminder.category.color.opacity(0.5), radius: 3)
                    Text(reminder.name)
                        .foregroundColor(.softBeige)
                }
                .padding()
                .background(Color.cardGradient)
                .cornerRadius(15)
                .shadow(color: .black.opacity(0.2), radius: 8)
            }
        }
        .opacity(opacity)
        .onAppear {
            withAnimation(.easeIn(duration: 0.8)) {
                opacity = 1.0
            }
        }
    }
}

struct HealthIndicators: View {
    let summary: (healthy: Int, observing: Int, sick: Int)
    let status: HealthStatus
    
    var total: Int { summary.healthy + summary.observing + summary.sick }
    
    var body: some View {
        if total == 0 {
            EmptyStateView(title: "No Birds Yet", subtitle: "Add birds to see health stats", imageName: "bird.fill")
        } else {
            ZStack {
                CircularProgressView(progress: Double(summary.healthy) / Double(total), color: .green, label: "Healthy")
                CircularProgressView(progress: Double(summary.observing) / Double(total), color: .yellow, label: "Observing", offset: Double(summary.healthy) / Double(total))
                CircularProgressView(progress: Double(summary.sick) / Double(total), color: .red, label: "Sick", offset: (Double(summary.healthy) + Double(summary.observing)) / Double(total))
            }
            .frame(height: 200)
            .overlay {
                VStack {
                    Text("\(total)")
                        .font(.largeTitle.bold())
                        .foregroundColor(.softBeige)
                    Text("Birds")
                        .font(.caption)
                        .foregroundColor(.softBeige.opacity(0.8))
                }
            }
        }
    }
}

struct CircularProgressView: View {
    let progress: Double
    let color: Color
    let label: String
    var offset: Double = 0.0
    
    var body: some View {
        GeometryReader { geo in
            let radius = min(geo.size.width, geo.size.height) / 2 - 8 // Adjust for line width
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let midFraction = offset + progress / 2
            let midAngleDegrees = -90 + midFraction * 360
            let midAngleRadians = midAngleDegrees * .pi / 180
            let labelX = center.x + radius * 0.6 * cos(midAngleRadians)
            let labelY = center.y + radius * 0.6 * sin(midAngleRadians)
            
            ZStack {
                Circle()
                    .trim(from: offset, to: offset + progress)
                    .stroke(color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                
                if progress > 0.05 { // Hide label for very small segments
                    Text(label)
                        .font(.caption)
                        .foregroundColor(color)
                        .position(x: labelX, y: labelY)
                }
            }
        }
    }
}

struct IndicatorCircle: View {
    let color: Color
    let count: Int
    let label: String
    
    var body: some View {
        VStack {
            Circle()
                .fill(color)
                .frame(width: 60, height: 60)
                .overlay(Text("\(count)").font(.headline).foregroundColor(.white))
                .shadow(color: color.opacity(0.6), radius: 5)
            Text(label)
                .font(.caption)
                .foregroundColor(.softBeige)
        }
    }
}

#Preview {
    HomeView()
}

struct GlassyCard<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.softBeige.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.softBeige.opacity(0.15), lineWidth: 1)
                    )
                    .shadow(color: .shadowColor, radius: 12, x: 0, y: 6)
                    .background(
                        VisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
                            .cornerRadius(24)
                    )
            )
    }
}

struct VisualEffectView: UIViewRepresentable {
    var effect: UIVisualEffect?
    
    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: effect)
    }
    
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = effect
    }
}

struct ParticleBackground: View {
    @Binding var isAnimating: Bool
    
    var body: some View {
        ZStack {
            ForEach(0..<20) { i in
                Circle()
                    .fill(Color.goldenYellow.opacity(0.1))
                    .frame(width: CGFloat.random(in: 4...12), height: CGFloat.random(in: 4...12))
                    .position(x: CGFloat.random(in: 0...UIScreen.main.bounds.width), y: CGFloat.random(in: 0...UIScreen.main.bounds.height))
                    .offset(y: isAnimating ? -UIScreen.main.bounds.height : 0)
                    .animation(.linear(duration: Double.random(in: 5...15)).repeatForever(autoreverses: false).delay(Double(i)/20), value: isAnimating)
            }
        }
        .blendMode(.screen)
    }
}
