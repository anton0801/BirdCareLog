import SwiftUI

struct SplashScreen: View {
    
    @StateObject var viewModel = CareTrackerViewModel()
    
    var body: some View {
        ZStack {
            if viewModel.currentCarePhase == .initializing || viewModel.showPermissionPrompt {
                SplashScreenView()
            }
            
            if viewModel.showPermissionPrompt {
                PushMainAppAcceptationView()
                    .environmentObject(viewModel)
            } else {
                switch viewModel.currentCarePhase {
                case .initializing:
                    EmptyView()
                    
                case .active:
                    if viewModel.careEndpoint != nil {
                        BirdCarePrimaryView()
                    } else {
                        ContentView()
                    }
                    
                case .archived:
                    ContentView()
                    
                case .offline:
                    NoConnectionView()
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ConversionDataReceived"))) { notification in
            if let data = notification.userInfo?["conversionData"] as? [String: Any] {
                viewModel.handleInstallDataReceived(data)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("deeplink_values"))) { notification in
            if let data = notification.userInfo?["deeplinksData"] as? [String: Any] {
                viewModel.handleLinkParamsReceived(data)
            }
        }
    }
    
}

struct SplashScreenView: View {
    @State private var scale: CGFloat = 0.1
    @State private var opacity: Double = 0.0
    @State private var rotation: Double = 0.0
    @State private var featherOffset: CGFloat = -200
    @State private var featherOpacity: Double = 0.0
    
    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            ZStack {
                Color.gradientBackground
                    .ignoresSafeArea()
                
                Image("main_back")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .ignoresSafeArea()
                    .opacity(0.7)
                
                ForEach(0..<5) { i in
                    Image(systemName: "leaf")
                        .resizable()
                        .frame(width: 30, height: 30)
                        .foregroundColor(.goldenYellow.opacity(0.5))
                        .offset(y: featherOffset + CGFloat(i * 50))
                        .opacity(featherOpacity)
                        .rotationEffect(.degrees(Double(i * 45)))
                        .animation(.easeInOut(duration: 3.0).delay(Double(i) * 0.5).repeatForever(autoreverses: true), value: featherOffset)
                }
                
                if isLandscape {
                    HStack {
                        Image("bird_care_log_logo")
                            .resizable()
                            .frame(width: geo.size.height, height: geo.size.height * 0.8)
                        Spacer()
                        Image("bird_logo")
                            .resizable()
                            .frame(width: geo.size.height, height: geo.size.height)
                    }
                } else {
                    VStack {
                        Image("bird_care_log_logo")
                            .resizable()
                            .frame(width: geo.size.width, height: geo.size.width * 0.8)
                        Spacer()
                    }
                    
                    VStack {
                        Spacer()
                        Image("bird_logo")
                            .resizable()
                            .frame(width: geo.size.width, height: geo.size.width * 1.1)
                    }
                }
                
                VStack {
                    Image(systemName: "bird.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 150, height: 150)
                        .foregroundColor(.goldenYellow)
                        .scaleEffect(scale)
                        .opacity(opacity)
                        .rotationEffect(.degrees(rotation))
                        .shadow(color: .goldenYellow.opacity(0.5), radius: 10)
                }
            }
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.4)) {
                    scale = 1.2
                    opacity = 1.0
                }
                withAnimation(.linear(duration: 3.0).repeatForever(autoreverses: false)) {
                    rotation = 360.0
                }
                withAnimation(.easeInOut(duration: 2.0).delay(0.5)) {
                    featherOffset = 200
                    featherOpacity = 1.0
                }
            }
        }
        .ignoresSafeArea()
    }
}

#Preview {
    PushMainAppAcceptationView()
}

struct NoConnectionView: View {
    
    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            ZStack {
                Color.gradientBackground
                    .ignoresSafeArea()
                
                Image("main_back")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .ignoresSafeArea()
                    .opacity(0.7)
                
                if isLandscape {
                    HStack {
                        Image("bird_care_log_logo")
                            .resizable()
                            .frame(width: geo.size.height, height: geo.size.height * 0.8)
                        Spacer()
                        Image("bird_logo")
                            .resizable()
                            .frame(width: geo.size.height, height: geo.size.height)
                    }
                } else {
                    VStack {
                        Image("bird_care_log_logo")
                            .resizable()
                            .frame(width: geo.size.width, height: geo.size.width * 0.8)
                        Spacer()
                    }
                    
                    VStack {
                        Spacer()
                        Image("bird_logo")
                            .resizable()
                            .frame(width: geo.size.width, height: geo.size.width * 1.1)
                    }
                }
                
                Image("internet_issue_back")
                    .resizable()
                    .frame(width: 300, height: 300)
                
                VStack {
                    Text("PLEASE, CHECK YOUR INTERNET CONNECTION AND RESTART")
                        .frame(width: 200)
                        .foregroundColor(.white)
                        .font(.custom("AlfaSlabOne-Regular", size: 18))
                        .multilineTextAlignment(.center)
                }
                
            }
        }
        .ignoresSafeArea()
    }
    
}

struct PushMainAppAcceptationView: View {
    
    @EnvironmentObject var viewModel: CareTrackerViewModel
    
    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            ZStack {
                Color.gradientBackground
                    .ignoresSafeArea()
                
                Image(isLandscape ? "push_second_bg" : "push_main_bg")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .ignoresSafeArea()
                
                
                VStack(spacing: 18) {
                    Spacer()
                    
                    texts
                    
                    Button {
                        viewModel.processPermissionApproval()
                    } label: {
                        Image("push_accept_btn")
                            .resizable()
                            .frame(width: 350, height: 55)
                    }
                    
                    Button {
                        viewModel.processPermissionSkip()
                    } label: {
                        Image("skip")
                            .resizable()
                            .frame(width: 50, height: 25)
                    }
                    .padding(.bottom, 24)
                }
                
            }
        }
        .ignoresSafeArea()
    }
    
    private var texts: some View {
        VStack(spacing: 18) {
            Text("ALLOW NOTIFICATIONS ABOUT BONUSES AND PROMOS")
                .foregroundColor(.white)
                .font(.custom("AlfaSlabOne-Regular", size: 18))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 42)
            
            Text("STAY TUNED WITH BEST OFFERS FROM OUR CASINO")
                .foregroundColor(.white)
                .font(.custom("AlfaSlabOne-Regular", size: 14))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 42)
        }
    }
    
}
