//
//  HistoryListView.swift
//  SottoVoce
//
//  Displays transcription history with search and delete functionality
//

import SwiftUI

struct HistoryListView: View {
    @State private var history: [TranscriptionHistoryEntry] = []
    @State private var searchText = ""
    @State private var showingDeleteAllAlert = false

    var filteredHistory: [TranscriptionHistoryEntry] {
        if searchText.isEmpty {
            return history
        }
        return history.filter { $0.text.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationView {
            Group {
                if history.isEmpty {
                    emptyStateView
                } else {
                    historyList
                }
            }
            .navigationTitle("History")
            .searchable(text: $searchText, prompt: "Search transcriptions")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(role: .destructive, action: {
                            showingDeleteAllAlert = true
                        }) {
                            Label("Clear All History", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .disabled(history.isEmpty)
                }
            }
            .alert("Clear All History", isPresented: $showingDeleteAllAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete All", role: .destructive) {
                    HistoryManager.shared.clearAll()
                    loadHistory()
                }
            } message: {
                Text("Are you sure you want to delete all \(history.count) transcription(s)? This cannot be undone.")
            }
        }
        .onAppear {
            loadHistory()
        }
        .refreshable {
            loadHistory()
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "waveform")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No Transcriptions Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Your transcription history will appear here")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private var historyList: some View {
        List {
            if filteredHistory.isEmpty {
                Text("No results found")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(filteredHistory) { entry in
                    NavigationLink(destination: HistoryDetailView(entry: entry, onDelete: {
                        deleteEntry(entry)
                    })) {
                        HistoryRowView(entry: entry)
                    }
                }
                .onDelete(perform: deleteEntries)
            }
        }
    }

    private func loadHistory() {
        history = HistoryManager.shared.getAllEntries()
    }

    private func deleteEntries(at offsets: IndexSet) {
        let entriesToDelete = offsets.map { filteredHistory[$0] }
        for entry in entriesToDelete {
            HistoryManager.shared.deleteEntry(by: entry.id)
        }
        loadHistory()
    }

    private func deleteEntry(_ entry: TranscriptionHistoryEntry) {
        HistoryManager.shared.deleteEntry(by: entry.id)
        loadHistory()
    }
}

struct HistoryRowView: View {
    let entry: TranscriptionHistoryEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(entry.preview)
                .font(.body)
                .lineLimit(2)

            HStack {
                Label(entry.relativeTimestamp, systemImage: "clock")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                if let duration = entry.duration {
                    Text(formatDuration(duration))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(entry.profileName)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.1))
                    .cornerRadius(4)
            }
        }
        .padding(.vertical, 4)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        } else {
            return "\(seconds)s"
        }
    }
}

struct HistoryDetailView: View {
    let entry: TranscriptionHistoryEntry
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingDeleteAlert = false
    @State private var showingCopyConfirmation = false
    @State private var showingShareSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Text content
                Text(entry.text)
                    .font(.body)
                    .textSelection(.enabled)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)

                // Metadata
                VStack(alignment: .leading, spacing: 12) {
                    metadataRow(label: "Date", value: entry.formattedTimestamp, icon: "calendar")
                    metadataRow(label: "Profile", value: entry.profileName, icon: "person.text.rectangle")
                    metadataRow(label: "Backend", value: entry.backend.capitalized, icon: "cpu")

                    if let duration = entry.duration {
                        metadataRow(label: "Duration", value: formatDuration(duration), icon: "timer")
                    }

                    if let confidence = entry.confidence {
                        let percentage = Int(confidence * 100)
                        metadataRow(label: "Confidence", value: "\(percentage)%", icon: "checkmark.circle")
                    }

                    metadataRow(label: "Word Count", value: "\(entry.text.split(separator: " ").count)", icon: "text.word.spacing")
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)

                Spacer()
            }
            .padding()
        }
        .navigationTitle("Transcription")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: {
                        UIPasteboard.general.string = entry.text
                        showingCopyConfirmation = true
                    }) {
                        Label("Copy Text", systemImage: "doc.on.doc")
                    }

                    Button(action: {
                        showingShareSheet = true
                    }) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }

                    Divider()

                    Button(role: .destructive, action: {
                        showingDeleteAlert = true
                    }) {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Delete Transcription", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                onDelete()
                dismiss()
            }
        } message: {
            Text("Are you sure you want to delete this transcription? This cannot be undone.")
        }
        .sheet(isPresented: $showingShareSheet) {
            if #available(iOS 16.0, *) {
                ShareLink(item: entry.text) {
                    Label("Share Transcription", systemImage: "square.and.arrow.up")
                }
                .presentationDetents([.medium])
            } else {
                ActivityView(activityItems: [entry.text])
            }
        }
        .overlay(alignment: .top) {
            if showingCopyConfirmation {
                Text("Copied to clipboard")
                    .font(.caption)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray))
                    .foregroundColor(.white)
                    .cornerRadius(8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation {
                                showingCopyConfirmation = false
                            }
                        }
                    }
                    .padding(.top, 8)
            }
        }
    }

    private func metadataRow(label: String, value: String, icon: String) -> some View {
        HStack {
            Label(label, systemImage: icon)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)

            Text(value)
                .fontWeight(.medium)

            Spacer()
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        } else {
            return "\(seconds)s"
        }
    }
}

// UIKit wrapper for UIActivityViewController (iOS 15 fallback)
struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]
    let applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    HistoryListView()
}
