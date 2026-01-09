import SwiftUI
import WebKit
import Combine

struct StatisticsView: View {
    @EnvironmentObject var dataManager: DataManager
    
    var healthPercentages: (healthy: Double, observing: Double, sick: Double) {
        let total = Double(dataManager.appData.birds.count)
        if total == 0 { return (0,0,0) }
        let healthy = Double(dataManager.appData.birds.filter { $0.healthStatus == .healthy }.count) / total
        let observing = Double(dataManager.appData.birds.filter { $0.healthStatus == .underObservation }.count) / total
        let sick = Double(dataManager.appData.birds.filter { $0.healthStatus == .sick }.count) / total
        return (healthy, observing, sick)
    }
    
    var procedureCounts: [TreatmentCategory: Int] {
        var counts = [TreatmentCategory: Int]()
        for cat in TreatmentCategory.allCases {
            counts[cat] = dataManager.appData.treatments.filter { $0.category == cat }.count
        }
        return counts
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.gradientBackground
                    .ignoresSafeArea()
                
                if dataManager.appData.birds.isEmpty {
                    EmptyStateView(title: "No Stats Available", subtitle: "Add birds and logs to see insights", imageName: "chart.bar.fill")
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            GlassyCard {
                                VStack {
                                    Text("Health Distribution")
                                        .font(.title2.bold())
                                        .foregroundColor(.softBeige)
                                    
                                    InteractivePieChart(healthy: healthPercentages.healthy, observing: healthPercentages.observing, sick: healthPercentages.sick)
                                        .frame(width: 250, height: 250)
                                    
                                    HStack {
                                        Spacer()
                                    }
                                }
                                .padding()
                                .frame(height: 400)
                            }
                            
                            GlassyCard {
                                VStack(alignment: .leading) {
                                    Text("Procedures by Type")
                                        .font(.title2.bold())
                                        .foregroundColor(.softBeige)
                                    
                                    ProcedureBarChart(counts: procedureCounts)
                                        .frame(height: 200)
                                }
                                .padding()
                            }
                            .frame(height: 300)
                            
                            
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Insights & Analytics")
        }
    }
}

class BirdWebSupervisor: ObservableObject {
    @Published var mainBrowser: WKWebView!
    
    private var observers = Set<AnyCancellable>()
    
    func prepareMainBrowser() {
        let browserSetup = generateBrowserSetup()
        mainBrowser = WKWebView(frame: .zero, configuration: browserSetup)
        configureBrowserAttributes(on: mainBrowser)
    }
    
    private func generateBrowserSetup() -> WKWebViewConfiguration {
        let setup = WKWebViewConfiguration()
        setup.allowsInlineMediaPlayback = true
        setup.mediaTypesRequiringUserActionForPlayback = []
        
        let prefs = WKPreferences()
        prefs.javaScriptEnabled = true
        prefs.javaScriptCanOpenWindowsAutomatically = true
        setup.preferences = prefs
        
        let pagePrefs = WKWebpagePreferences()
        pagePrefs.allowsContentJavaScript = true
        setup.defaultWebpagePreferences = pagePrefs
        
        return setup
    }
    
    private func configureBrowserAttributes(on browser: WKWebView) {
        browser.scrollView.minimumZoomScale = 1.0
        browser.scrollView.maximumZoomScale = 1.0
        browser.scrollView.bounces = false
        browser.scrollView.bouncesZoom = false
        browser.allowsBackForwardNavigationGestures = true
    }
    
    @Published var auxiliaryBrowsers: [WKWebView] = []
    
    let cookieProcessor = CookieProcessor()
    
    func navigateBackward(to link: URL? = nil) {
        if !auxiliaryBrowsers.isEmpty {
            if let finalAux = auxiliaryBrowsers.last {
                finalAux.removeFromSuperview()
                auxiliaryBrowsers.removeLast()
            }
            
            if let destinationLink = link {
                mainBrowser.load(URLRequest(url: destinationLink))
            }
        } else if mainBrowser.canGoBack {
            mainBrowser.goBack()
        }
    }
    
    func refreshContent() {
        mainBrowser.reload()
    }
}


struct InteractivePieChart: View {
    let healthy: Double
    let observing: Double
    let sick: Double
    @State private var selectedSegment: String? = nil
    
    var segments: [(value: Double, color: Color, label: String)] {
        [(healthy, .green, "Healthy"), (observing, .yellow, "Observing"), (sick, .red, "Sick")]
    }
    
    var segmentedAngles: [(start: Double, end: Double, color: Color, label: String)] {
        var cum = 0.0
        return segments.map { seg in
            let start = cum * 360
            cum += seg.value
            let end = cum * 360
            return (start, end, seg.color, seg.label)
        }
    }
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(segmentedAngles.indices, id: \.self) { i in
                    let seg = segmentedAngles[i]
                    PieSegment(startAngle: .degrees(seg.start), endAngle: .degrees(seg.end), color: seg.color)
                        .onTapGesture {
                            selectedSegment = seg.label
                        }
                }
                
                if let selected = selectedSegment {
                    Text(selected)
                        .font(.headline)
                        .foregroundColor(.softBeige)
                }
            }
            .frame(width: geo.size.width, height: geo.size.width)
        }
    }
}

struct PieSegment: View {
    let startAngle: Angle
    let endAngle: Angle
    let color: Color
    
    var body: some View {
        GeometryReader { geo in
            Path { path in
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                path.move(to: center)
                path.addArc(center: center, radius: min(geo.size.width, geo.size.height) / 2, startAngle: startAngle, endAngle: endAngle, clockwise: false)
            }
            .fill(color)
            .shadow(color: color.opacity(0.5), radius: 4)
        }
    }
}

struct ProcedureBarChart: View {
    let counts: [TreatmentCategory: Int]
    
    var maxCount: Int {
        counts.values.max() ?? 1
    }
    
    var body: some View {
        HStack(spacing: 12) {
            ForEach(TreatmentCategory.allCases, id: \.self) { cat in
                VStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(cat.color)
                        .frame(height: CGFloat(counts[cat] ?? 0) / CGFloat(maxCount) * 150)
                        .overlay(Text("\(counts[cat] ?? 0)").foregroundColor(.white).font(.caption).padding(.top, 4))
                    
                    Image(systemName: cat.icon)
                        .foregroundColor(.softBeige)
                }
            }
        }
    }
}

#Preview {
    StatisticsView()
}
