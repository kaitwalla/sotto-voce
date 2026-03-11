import SwiftUI

struct ProfileListView: View {
    @StateObject private var viewModel: ProfileListViewModel
    @State private var showingTemplateSheet = false
    @State private var showingDeleteAlert = false
    @State private var deleteAlertMessage = ""
    @State private var showingExportSheet = false
    @State private var showingExportSelection = false
    @State private var showingImportPicker = false
    @State private var showingConflictResolution = false
    @State private var importConflicts: [ProfileManager.ImportConflict] = []
    @State private var pendingImportData: Data?
    @State private var selectedProfilesForExport: Set<UUID> = []
    @State private var exportDocument: ProfileExportDocument?

    init(profileManager: ProfileManager = .shared) {
        _viewModel = StateObject(wrappedValue: ProfileListViewModel(profileManager: profileManager))
    }

    private func generateExportFilename() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        let timestamp = formatter.string(from: Date())
        return "SottoVoce-Profiles-\(timestamp).json"
    }

    var body: some View {
        NavigationView {
            Group {
                if viewModel.profiles.isEmpty {
                    emptyStateView
                } else {
                    profileListContent
                }
            }
            .navigationTitle("Profiles")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button(action: { showingImportPicker = true }) {
                            Label("Import Profiles", systemImage: "square.and.arrow.down")
                        }
                        Button(action: { showingExportSelection = true }) {
                            Label("Export Profiles", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingTemplateSheet = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingTemplateSheet) {
                TemplateChooserSheet(
                    isPresented: $showingTemplateSheet,
                    onSelectTemplate: { template, customName in
                        viewModel.addProfileFromTemplate(template, customName: customName)
                    }
                )
            }
            .sheet(isPresented: $showingExportSelection) {
                ExportSelectionSheet(
                    profiles: viewModel.profiles,
                    isPresented: $showingExportSelection,
                    onExport: { selectedProfiles in
                        exportDocument = ProfileExportDocument(profiles: selectedProfiles)
                        showingExportSheet = true
                    }
                )
            }
            .sheet(isPresented: $showingConflictResolution) {
                ImportConflictResolutionSheet(
                    conflicts: importConflicts,
                    isPresented: $showingConflictResolution,
                    onResolve: { resolutions in
                        viewModel.resolveImportConflicts(data: pendingImportData!, resolutions: resolutions)
                        pendingImportData = nil
                    }
                )
            }
            .fileImporter(
                isPresented: $showingImportPicker,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                viewModel.handleImport(result: result) { conflicts, data in
                    if conflicts.isEmpty {
                        // No conflicts, import directly
                        viewModel.resolveImportConflicts(data: data, resolutions: [:])
                    } else {
                        // Show conflict resolution
                        importConflicts = conflicts
                        pendingImportData = data
                        showingConflictResolution = true
                    }
                }
            }
            .fileExporter(
                isPresented: $showingExportSheet,
                document: exportDocument,
                contentType: .json,
                defaultFilename: generateExportFilename()
            ) { result in
                viewModel.handleExport(result: result)
                exportDocument = nil
            }
            .onAppear {
                viewModel.loadProfiles()
            }
            .alert("Cannot Delete Profile", isPresented: $showingDeleteAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(deleteAlertMessage)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("No Profiles Yet")
                .font(.title2)
                .fontWeight(.semibold)
            Text("Create a profile to customize how your transcriptions are formatted")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button(action: { showingTemplateSheet = true }) {
                Label("Create Profile", systemImage: "plus.circle.fill")
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
    }

    private var profileListContent: some View {
        List {
            ForEach(viewModel.profiles) { profile in
                NavigationLink(destination: ProfileEditorView(profile: profile, profileManager: viewModel.profileManager)) {
                    ProfileRowView(
                        profile: profile,
                        isActive: viewModel.isActiveProfile(profile),
                        onSetDefault: { viewModel.setAsDefault(profile) },
                        onDuplicate: { viewModel.duplicate(profile) }
                    )
                }
            }
            .onDelete { offsets in
                let result = viewModel.deleteProfiles(at: offsets)
                if let errorMessage = result {
                    deleteAlertMessage = errorMessage
                    showingDeleteAlert = true
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

struct ProfileRowView: View {
    let profile: TranscriptionProfile
    let isActive: Bool
    let onSetDefault: () -> Void
    let onDuplicate: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(profile.name)
                        .font(.headline)
                    if isActive {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.accentColor)
                            .font(.caption)
                    }
                }

                Text(profileSummary)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Menu {
                Button(action: onSetDefault) {
                    Label("Set as Default", systemImage: "star.fill")
                }
                Button(action: onDuplicate) {
                    Label("Duplicate", systemImage: "doc.on.doc")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .foregroundColor(.secondary)
            }
        }
        .contextMenu {
            Button(action: onSetDefault) {
                Label("Set as Default", systemImage: "star.fill")
            }
            Button(action: onDuplicate) {
                Label("Duplicate", systemImage: "doc.on.doc")
            }
        }
    }

    private var profileSummary: String {
        var parts: [String] = []

        // Capitalization
        switch profile.capitalizationStyle {
        case .none: parts.append("No caps")
        case .sentences: parts.append("Sentences")
        case .allWords: parts.append("All words")
        case .lowercase: parts.append("lowercase")
        case .uppercase: parts.append("UPPERCASE")
        }

        // Punctuation
        switch profile.punctuationStyle {
        case .none: parts.append("No punct")
        case .standard: parts.append("Standard")
        case .minimal: parts.append("Minimal")
        }

        // Code formatting
        if profile.codeFormatting {
            parts.append("Code")
        }

        // Custom words count
        if !profile.customWords.isEmpty {
            parts.append("\(profile.customWords.count) custom words")
        }

        // Text replacements count
        if !profile.textReplacements.isEmpty {
            parts.append("\(profile.textReplacements.count) replacements")
        }

        return parts.joined(separator: " • ")
    }
}

// MARK: - ViewModel

@MainActor
class ProfileListViewModel: ObservableObject {
    @Published var profiles: [TranscriptionProfile] = []
    let profileManager: ProfileManager

    init(profileManager: ProfileManager = .shared) {
        self.profileManager = profileManager
        loadProfiles()
    }

    func loadProfiles() {
        profiles = profileManager.loadProfiles()
    }

    func addNewProfile() {
        let newProfile = TranscriptionProfile(name: "New Profile")
        profileManager.saveProfile(newProfile)
        loadProfiles()
    }

    func addProfileFromTemplate(_ template: TranscriptionProfile?, customName: String? = nil) {
        let newProfile: TranscriptionProfile
        if let template = template {
            // Create a new profile based on the template with a new ID
            newProfile = TranscriptionProfile(
                name: customName ?? template.name,
                capitalizationStyle: template.capitalizationStyle,
                punctuationStyle: template.punctuationStyle,
                lineBreakStyle: template.lineBreakStyle,
                codeFormatting: template.codeFormatting,
                customWords: template.customWords,
                textReplacements: template.textReplacements,
                prompt: template.prompt  // Include the custom prompt from template
            )
        } else {
            // Blank profile
            newProfile = TranscriptionProfile(name: customName ?? "New Profile")
        }
        profileManager.saveProfile(newProfile)
        loadProfiles()
    }

    func deleteProfiles(at offsets: IndexSet) -> String? {
        for index in offsets {
            let profile = profiles[index]

            // Prevent deleting the default profile
            if profile.id == TranscriptionProfile.default.id {
                return "The default profile cannot be deleted."
            }

            // Prevent deleting the active profile
            if isActiveProfile(profile) {
                return "Cannot delete the currently active profile. Please select a different profile first."
            }

            profileManager.deleteProfile(profile)
        }
        loadProfiles()
        return nil
    }

    func isActiveProfile(_ profile: TranscriptionProfile) -> Bool {
        profileManager.getActiveProfile().id == profile.id
    }

    func setAsDefault(_ profile: TranscriptionProfile) {
        profileManager.setActiveProfile(profile)
        objectWillChange.send()
    }

    func duplicate(_ profile: TranscriptionProfile) {
        _ = profileManager.duplicateProfile(profile)
        loadProfiles()
    }

    func handleExport(result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            print("Profiles exported to: \(url)")
        case .failure(let error):
            print("Export failed: \(error)")
        }
    }

    func handleImport(result: Result<[URL], Error>, completion: @escaping ([ProfileManager.ImportConflict], Data) -> Void) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }

            do {
                let data = try Data(contentsOf: url)
                let conflicts = try profileManager.detectImportConflicts(from: data)
                completion(conflicts, data)
            } catch {
                print("Import failed: \(error)")
            }

        case .failure(let error):
            print("Import failed: \(error)")
        }
    }

    func resolveImportConflicts(data: Data, resolutions: [String: ProfileManager.ImportConflictResolution]) {
        do {
            let count = try profileManager.importProfiles(from: data, conflictResolutions: resolutions)
            print("Imported \(count) profiles")
            loadProfiles()
        } catch {
            print("Import failed: \(error)")
        }
    }
}

// MARK: - Template Chooser Sheet

struct TemplateChooserSheet: View {
    @Binding var isPresented: Bool
    let onSelectTemplate: (TranscriptionProfile?, String?) -> Void
    @State private var selectedTemplate: TranscriptionProfile?
    @State private var showingNameInput = false
    @State private var profileName = ""

    var body: some View {
        NavigationView {
            List {
                Section {
                    Button(action: {
                        selectedTemplate = nil
                        profileName = "New Profile"
                        showingNameInput = true
                    }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Blank Profile")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text("Start from scratch with default settings")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "doc")
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("Start Fresh")
                }

                Section {
                    ForEach(TranscriptionProfile.templates) { template in
                        Button(action: {
                            selectedTemplate = template
                            profileName = template.name
                            showingNameInput = true
                        }) {
                            TemplateRowView(template: template)
                        }
                    }
                } header: {
                    Text("Templates")
                } footer: {
                    Text("Choose a template that matches your needs. You can customize it after creation.")
                }
            }
            .navigationTitle("New Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
            .alert("Name Your Profile", isPresented: $showingNameInput) {
                TextField("Profile Name", text: $profileName)
                Button("Create") {
                    if !profileName.trimmingCharacters(in: .whitespaces).isEmpty {
                        onSelectTemplate(selectedTemplate, profileName)
                        isPresented = false
                    }
                }
                Button("Cancel", role: .cancel) {
                    showingNameInput = false
                }
            } message: {
                Text("Enter a name for your new profile")
            }
        }
    }
}

struct TemplateRowView: View {
    let template: TranscriptionProfile

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(template.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                Text(templateDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            Image(systemName: templateIcon)
                .foregroundColor(.accentColor)
        }
    }

    private var templateDescription: String {
        if #available(iOS 26.0, *) {
            // Show AI-enhanced descriptions on iOS 26+
            switch template.name {
            case "Code":
                return "✨ AI-powered formatting for code and technical content"
            case "Email":
                return "✨ AI-enhanced professional formatting for business communication"
            case "Casual":
                return "✨ AI-based relaxed formatting for informal messages"
            case "Bullet List":
                return "✨ AI-powered bullet point formatting for ideas and steps"
            case "Task List":
                return "✨ AI-powered checklist for shopping, to-dos, and tasks"
            default:
                if template.prompt != nil {
                    return "✨ AI-enhanced custom template"
                }
                return "Custom template"
            }
        } else {
            // Standard descriptions for iOS < 26
            switch template.name {
            case "Code":
                return "Optimized for code and technical content with minimal formatting"
            case "Email":
                return "Professional formatting for business communication"
            case "Casual":
                return "Relaxed formatting for informal messages"
            case "Bullet List":
                return "Organize thoughts as bullet points"
            case "Task List":
                return "Format shopping lists, to-dos, and tasks with checkboxes"
            default:
                return "Custom template"
            }
        }
    }

    private var templateIcon: String {
        switch template.name {
        case "Code":
            return "chevron.left.forwardslash.chevron.right"
        case "Email":
            return "envelope"
        case "Casual":
            return "message"
        case "Bullet List":
            return "list.bullet"
        case "Task List":
            return "checklist"
        default:
            return "doc"
        }
    }
}

// MARK: - Export Selection Sheet

struct ExportSelectionSheet: View {
    let profiles: [TranscriptionProfile]
    @Binding var isPresented: Bool
    let onExport: ([TranscriptionProfile]) -> Void

    @State private var selectedProfiles: Set<UUID> = []

    var body: some View {
        NavigationView {
            List {
                Section {
                    Button(action: {
                        if selectedProfiles.count == exportableProfiles.count {
                            selectedProfiles.removeAll()
                        } else {
                            selectedProfiles = Set(exportableProfiles.map { $0.id })
                        }
                    }) {
                        HStack {
                            Text(selectedProfiles.count == exportableProfiles.count ? "Deselect All" : "Select All")
                            Spacer()
                            if selectedProfiles.count > 0 {
                                Text("(\(selectedProfiles.count) selected)")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                Section {
                    ForEach(exportableProfiles) { profile in
                        Button(action: {
                            if selectedProfiles.contains(profile.id) {
                                selectedProfiles.remove(profile.id)
                            } else {
                                selectedProfiles.insert(profile.id)
                            }
                        }) {
                            HStack {
                                Image(systemName: selectedProfiles.contains(profile.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(selectedProfiles.contains(profile.id) ? .accentColor : .secondary)
                                Text(profile.name)
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                        }
                    }
                } header: {
                    Text("Profiles")
                } footer: {
                    Text("The default profile is built-in and cannot be exported.")
                }
            }
            .navigationTitle("Select Profiles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Export") {
                        let selected = profiles.filter { selectedProfiles.contains($0.id) }
                        onExport(selected)
                        isPresented = false
                    }
                    .disabled(selectedProfiles.isEmpty)
                }
            }
            .onAppear {
                // Select all by default
                selectedProfiles = Set(exportableProfiles.map { $0.id })
            }
        }
    }

    private var exportableProfiles: [TranscriptionProfile] {
        profiles
    }
}

// MARK: - Import Conflict Resolution Sheet

struct ImportConflictResolutionSheet: View {
    let conflicts: [ProfileManager.ImportConflict]
    @Binding var isPresented: Bool
    let onResolve: ([String: ProfileManager.ImportConflictResolution]) -> Void

    @State private var resolutions: [String: ProfileManager.ImportConflictResolution] = [:]

    var body: some View {
        NavigationView {
            List {
                Section {
                    Text("The following profiles have name conflicts with existing profiles. Choose how to handle each:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                ForEach(conflicts, id: \.importedProfile.id) { conflict in
                    ConflictRowView(
                        conflict: conflict,
                        resolution: resolutions[conflict.importedProfile.name] ?? .keepBoth,
                        onChangeResolution: { resolution in
                            resolutions[conflict.importedProfile.name] = resolution
                        }
                    )
                }
            }
            .navigationTitle("Resolve Conflicts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Import") {
                        onResolve(resolutions)
                        isPresented = false
                    }
                }
            }
        }
    }
}

struct ConflictRowView: View {
    let conflict: ProfileManager.ImportConflict
    let resolution: ProfileManager.ImportConflictResolution
    let onChangeResolution: (ProfileManager.ImportConflictResolution) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(conflict.importedProfile.name)
                .font(.headline)

            Picker("Resolution", selection: Binding(
                get: { resolution },
                set: { onChangeResolution($0) }
            )) {
                Text("Keep Both").tag(ProfileManager.ImportConflictResolution.keepBoth)
                Text("Replace Existing").tag(ProfileManager.ImportConflictResolution.replace)
                Text("Skip").tag(ProfileManager.ImportConflictResolution.skip)
            }
            .pickerStyle(.segmented)

            switch resolution {
            case .keepBoth:
                Text("Will import as \"\(conflict.importedProfile.name) (Imported)\"")
                    .font(.caption)
                    .foregroundColor(.secondary)
            case .replace:
                Text("Will replace existing profile with imported version")
                    .font(.caption)
                    .foregroundColor(.orange)
            case .skip:
                Text("Will not import this profile")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Export Document

import UniformTypeIdentifiers

struct ProfileExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    static var writableContentTypes: [UTType] { [.json] }

    var profiles: [TranscriptionProfile]

    init(profiles: [TranscriptionProfile]) {
        self.profiles = profiles
    }

    init(configuration: ReadConfiguration) throws {
        // Not used for export-only document, but required by protocol
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let exportData = try decoder.decode(ProfileManager.ProfileExportData.self, from: data)
        self.profiles = exportData.profiles
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try ProfileManager.shared.exportProfiles(profiles)
        return FileWrapper(regularFileWithContents: data)
    }
}

#Preview {
    ProfileListView()
}

#Preview("Template Chooser") {
    TemplateChooserSheet(isPresented: .constant(true), onSelectTemplate: { _, _ in })
}
