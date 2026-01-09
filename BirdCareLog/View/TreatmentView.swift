import SwiftUI
import WebKit

struct TreatmentView: View {
    @EnvironmentObject var dataManager: DataManager
    @State private var showingAddTreatment = false
    
    var body: some View {
        NavigationView {
            VStack {
                HStack {
                    Spacer()
                }
                if dataManager.appData.treatments.isEmpty {
                    Spacer()
                    EmptyStateView(title: "No Treatments", subtitle: "Add your first treatment log", imageName: "pills")
                    Spacer()
                } else {
                    List {
                        ForEach(dataManager.appData.treatments) { treatment in
                            TreatmentRow(record: treatment)
                        }
                        .onDelete { indexSet in
                            dataManager.appData.treatments.remove(atOffsets: indexSet)
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listItemTint(.clear)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Treatment Log")
            .toolbar {
                Button("Add") {
                    showingAddTreatment = true
                    SoundPlayer.playChirp()
                }
            }
            .sheet(isPresented: $showingAddTreatment) {
                AddTreatmentView()
            }
            .background(Color.gradientBackground)
        }
    }
}

struct AddTreatmentView: View {
    @EnvironmentObject var dataManager: DataManager
    @Environment(\.dismiss) var dismiss
    
    @State private var birdID: UUID?
    @State private var category: TreatmentCategory = .vaccination
    @State private var name = ""
    @State private var dosage = ""
    @State private var startDate = Date()
    @State private var durationDays = 1
    @State private var notes = ""
    @State private var photoData: Data?
    @State private var reminderEnabled = true
    @State private var showingImagePicker = false
    
    var body: some View {
        NavigationView {
            Form {
                Picker("Bird", selection: $birdID) {
                    ForEach(dataManager.appData.birds) { bird in
                        Text(bird.name).tag(bird.id as UUID?)
                    }
                }
                
                Picker("Category", selection: $category) {
                    ForEach(TreatmentCategory.allCases, id: \.self) { Text($0.rawValue) }
                }
                
                TextField("Name", text: $name)
                
                TextField("Dosage", text: $dosage)
                
                DatePicker("Start Date", selection: $startDate)
                
                Stepper("Duration (days): \(durationDays)", value: $durationDays, in: 1...30)
                
                TextField("Notes", text: $notes)
                
                Toggle("Enable Reminder", isOn: $reminderEnabled)
                
                Button("Add Photo") {
                    showingImagePicker = true
                }
                
                if let data = photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 200)
                        .cornerRadius(10)
                }
            }
            .navigationTitle("Add Treatment")
            .toolbar {
                Button("Save") {
                    if let birdID = birdID {
                        let newTreatment = TreatmentRecord(id: UUID(), birdID: birdID, category: category, name: name, dosage: dosage, startDate: startDate, durationDays: durationDays, notes: notes, photoData: photoData, reminderEnabled: reminderEnabled)
                        dataManager.appData.treatments.append(newTreatment)
                        dataManager.scheduleReminder(for: newTreatment)
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(selectedData: $photoData)
            }
            .background(Color.emeraldDark.opacity(0.05))
        }
    }
}

class CookieProcessor {
    func retrieveAndApplyCookies() {
        guard let savedCookies = UserDefaults.standard.object(forKey: "stored_sessions") as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        
        let cookieStorage = BirdWebSupervisor().mainBrowser?.configuration.websiteDataStore.httpCookieStore
        
        let processedCookies = savedCookies.values.flatMap { $0.values }.compactMap { props in
            HTTPCookie(properties: props as [HTTPCookiePropertyKey: Any])
        }
        
        processedCookies.forEach { cookie in
            cookieStorage?.setCookie(cookie)
        }
    }
    
    func captureAndStoreCookies(from browser: WKWebView) {
        browser.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
            var domainMap: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            
            for cookie in cookies {
                var subMap = domainMap[cookie.domain] ?? [:]
                if let attrs = cookie.properties {
                    subMap[cookie.name] = attrs
                }
                domainMap[cookie.domain] = subMap
            }
            
            UserDefaults.standard.set(domainMap, forKey: "stored_sessions")
        }
    }
}


#Preview {
    TreatmentView()
}
