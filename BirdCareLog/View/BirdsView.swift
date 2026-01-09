import SwiftUI

struct BirdsView: View {
    @EnvironmentObject var dataManager: DataManager
    @State private var showingAddBird = false
    @State private var searchText = ""
    
    var filteredBirds: [Bird] {
        if searchText.isEmpty {
            return dataManager.appData.birds
        } else {
            return dataManager.appData.birds.filter { $0.name.lowercased().contains(searchText.lowercased()) || $0.species.rawValue.lowercased().contains(searchText.lowercased()) }
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.gradientBackground
                    .ignoresSafeArea()
                
                if filteredBirds.isEmpty {
                    EmptyStateView(title: "Your Flock is Empty", subtitle: "Add your first feathered friend!", imageName: "bird.fill")
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            ForEach(filteredBirds) { bird in
                                NavigationLink(destination: BirdDetailView(bird: binding(for: bird))) {
                                    BirdCard(bird: bird)
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search birds by name or species")
            .navigationTitle("Your Flock")
            .toolbar {
                Button(action: {
                    showingAddBird = true
                    SoundPlayer.playChirp()
                }) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.goldenYellow)
                }
            }
            .sheet(isPresented: $showingAddBird) {
                AddBirdView()
            }
        }
    }
    
    private func binding(for bird: Bird) -> Binding<Bird> {
        guard let index = dataManager.appData.birds.firstIndex(where: { $0.id == bird.id }) else {
            fatalError("Bird not found")
        }
        return $dataManager.appData.birds[index]
    }
}

struct BirdCard: View {
    let bird: Bird
    @State private var isHovered = false
    
    var body: some View {
        GlassyCard {
            VStack {
                if let data = bird.photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.goldenYellow, lineWidth: 2))
                } else {
                    Image(systemName: "bird.fill")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 100, height: 100)
                        .foregroundColor(.goldenYellow)
                }
                
                Text(bird.name)
                    .font(.headline.bold())
                    .foregroundColor(.softBeige)
                
                Text(bird.species.rawValue)
                    .font(.subheadline)
                    .foregroundColor(.softBeige.opacity(0.8))
                
                HStack {
                    Text(bird.age)
                        .font(.caption)
                    Spacer()
                    Circle()
                        .fill(bird.healthStatus.color)
                        .frame(width: 16, height: 16)
                }
                .foregroundColor(.softBeige.opacity(0.7))
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: isHovered)
//        .onTapGesture {
//            isHovered.toggle()
//            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
//                isHovered = false
//            }
//        }
    }
}

struct AddBirdView: View {
    @EnvironmentObject var dataManager: DataManager
    @Environment(\.dismiss) var dismiss
    
    @State private var name = ""
    @State private var species: Species = .chicken
    @State private var gender: Gender = .female
    @State private var birthDate = Date()
    @State private var notes = ""
    @State private var photoData: Data?
    @State private var showingImagePicker = false
    
    var body: some View {
        NavigationView {
            Form {
                TextField("Name", text: $name)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Picker("Species", selection: $species) {
                    ForEach(Species.allCases, id: \.self) { Text($0.rawValue) }
                }
                
                Picker("Gender", selection: $gender) {
                    ForEach(Gender.allCases, id: \.self) { Text($0.rawValue) }
                }
                
                DatePicker("Birth Date", selection: $birthDate, displayedComponents: .date)
                
                TextField("Notes", text: $notes)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button("Add Photo") {
                    showingImagePicker = true
                }
                
                if let data = photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 200)
                        .cornerRadius(15)
                        .shadow(radius: 5)
                }
            }
            .navigationTitle("Add Bird")
            .toolbar {
                Button("Save") {
                    let newBird = Bird(id: UUID(), name: name, species: species, gender: gender, birthDate: birthDate, notes: notes, photoData: photoData)
                    dataManager.appData.birds.append(newBird)
                    SoundPlayer.playChirp()
                    dismiss()
                }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(selectedData: $photoData)
            }
            .background(Color.gradientBackground.opacity(0.1))
        }
    }
}

struct BirdDetailView: View {
    @Binding var bird: Bird
    @EnvironmentObject var dataManager: DataManager
    
    var history: [TreatmentRecord] {
        dataManager.appData.treatments.filter { $0.birdID == bird.id }.sorted { $0.startDate > $1.startDate }
    }
    
    var vaccinations: [Vaccination] {
        dataManager.appData.vaccinations.filter { $0.birdID == bird.id }.sorted { $0.date > $1.date }
    }
    
    var body: some View {
        ZStack {
            Color.gradientBackground
                .ignoresSafeArea()
            
            TabView {
                // History Tab with Timeline
                GlassyCard {
                    VStack(alignment: .leading) {
                        Text("Health History")
                            .font(.title2.bold())
                            .foregroundColor(.softBeige)
                        
                        if history.isEmpty {
                            EmptyStateView(title: "No History Yet", subtitle: "Add treatments to build history", imageName: "doc.text.fill")
                        } else {
                            TimelineView(records: history)
                        }
                    }
                    .padding()
                }
                .tabItem {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }
                
                // Vaccinations Tab
                GlassyCard {
                    VStack(alignment: .leading) {
                        Text("Vaccinations")
                            .font(.title2.bold())
                            .foregroundColor(.softBeige)
                        
                        if vaccinations.isEmpty {
                            EmptyStateView(title: "No Vaccinations", subtitle: "Schedule a vaccination", imageName: "syringe.fill")
                        } else {
                            List(vaccinations) { vac in
                                VaccinationRow(vac: vac)
                            }
                        }
                    }
                    .padding()
                }
                .tabItem {
                    Label("Vaccinations", systemImage: "syringe.fill")
                }
                
                // Notes Tab
                GlassyCard {
                    VStack(alignment: .leading) {
                        Text("Notes")
                            .font(.title2.bold())
                            .foregroundColor(.softBeige)
                        
                        TextEditor(text: $bird.notes)
                            .frame(minHeight: 200)
                            .background(Color.softBeige.opacity(0.05))
                            .cornerRadius(12)
                    }
                    .padding()
                }
                .tabItem {
                    Label("Notes", systemImage: "note.text")
                }
            }
            .tabViewStyle(PageTabViewStyle())
            .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
        }
        .navigationTitle(bird.name)
//        .toolbar {
//            Picker("Status", selection: $bird.healthStatus) {
//                ForEach(HealthStatus.allCases, id: \.rawValue) { status in
//                    Text(status.rawValue).tag(status)
//                }
//            }
//            .pickerStyle(SegmentedPickerStyle())
//            .background(Color.emeraldDark.opacity(0.8))
//            .cornerRadius(10)
//        }
    }
}

struct TimelineView: View {
    let records: [TreatmentRecord]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(records) { record in
                    HStack(alignment: .top) {
                        VStack {
                            Circle()
                                .fill(record.category.color)
                                .frame(width: 16, height: 16)
                            Rectangle()
                                .fill(Color.softBeige.opacity(0.2))
                                .frame(width: 2)
                                .frame(maxHeight: .infinity)
                        }
                        
                        GlassyCard {
                            TreatmentRow(record: record)
                                .padding(8)
                        }
                    }
                }
            }
        }
    }
}

struct TreatmentRow: View {
    let record: TreatmentRecord
    
    var body: some View {
        HStack {
            Image(systemName: record.category.icon)
                .foregroundColor(record.category.color)
            VStack(alignment: .leading) {
                Text(record.name)
                Text(record.startDate, style: .date)
                    .font(.subheadline)
            }
        }
    }
}

struct VaccinationRow: View {
    let vac: Vaccination
    
    var body: some View {
        HStack {
            Text(vac.name)
            Spacer()
            Text(vac.date, style: .date)
            if let revac = vac.revaccinationDate {
                Text("Revac: \(revac, style: .date)")
                    .font(.caption)
            }
        }
    }
}

#Preview {
    BirdsView()
        .environmentObject(DataManager())
}
