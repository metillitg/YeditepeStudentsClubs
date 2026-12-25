import SwiftUI

struct EventDetailView: View {
    @State private var viewModel: EventDetailViewModel
    @Environment(AppContainer.self) private var container

    init(viewModel: EventDetailViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        let event = viewModel.current
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(event.title).font(.title.bold())

                if let club = viewModel.club {
                    NavigationLink(value: club) {
                        HStack(spacing: 10) {
                            ClubAvatar(club: club, size: 36)
                            Text(club.name).font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(viewModel.dateText, systemImage: "calendar")
                        Label(viewModel.timeRangeText, systemImage: "clock")
                        Label(event.location, systemImage: "mappin.and.ellipse")
                        if let capacity = viewModel.capacityText { Label(capacity, systemImage: "person.2") }
                    }
                    .font(.subheadline)
                }

                if !event.details.isEmpty { Text(event.details).font(.body) }

                let clashes = viewModel.clashRows
                if !clashes.isEmpty { clashSection(clashes) }

                if viewModel.isOwner {
                    NavigationLink {
                        AttendanceView(viewModel: container.makeAttendanceViewModel(event: event))
                    } label: {
                        Label("Yoklama", systemImage: "qrcode.viewfinder").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .task { await viewModel.refreshCapacity() }
        .errorAlert($viewModel.error)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if viewModel.isStudent { goingButton }
        }
        .sheet(isPresented: $viewModel.showsConflictChoice) {
            ConflictChoiceSheet(viewModel: container.makeConflictChoiceViewModel(event: event, clashes: viewModel.goingConflicts))
        }
    }

    private var goingButton: some View {
        Button { Task { await viewModel.toggleGoing() } } label: {
            Label(viewModel.goingButtonTitle,
                  systemImage: viewModel.isFullForMe ? "person.fill.xmark" : (viewModel.isGoing ? "checkmark.circle.fill" : "plus.circle"))
                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .tint(viewModel.isGoing ? .green : .accentColor)
        .disabled(viewModel.isFullForMe)
        .controlSize(.large)
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(.bar)
    }

    private func clashSection(_ clashes: [EventRowItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Aynı saatte olan etkinlikler", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.bold()).foregroundStyle(.orange)
            ForEach(clashes) { row in
                NavigationLink(value: row.event) { EventRow(item: row) }.buttonStyle(.plain)
            }
        }
    }
}
