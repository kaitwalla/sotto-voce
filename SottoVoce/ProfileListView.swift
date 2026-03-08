import SwiftUI

struct ProfileListView: View {
    @StateObject private var viewModel: ProfileListViewModel
    @State private var showingTemplateSheet = false
    @State private var showingDeleteAlert = false
    @State private var deleteAlertMessage = ""

    init(profileManager: ProfileManager = .shared) {
        _viewModel = StateObject(wrappedValue: ProfileListViewModel(profileManager: profileManager))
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
                textReplacements: template.textReplacements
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
        switch template.name {
        case "Code":
            return "Optimized for code and technical content with minimal formatting"
        case "Email":
            return "Professional formatting for business communication"
        case "Casual":
            return "Relaxed formatting for informal messages"
        default:
            return "Custom template"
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
        default:
            return "doc"
        }
    }
}

#Preview {
    ProfileListView()
}

#Preview("Template Chooser") {
    TemplateChooserSheet(isPresented: .constant(true), onSelectTemplate: { _, _ in })
}
