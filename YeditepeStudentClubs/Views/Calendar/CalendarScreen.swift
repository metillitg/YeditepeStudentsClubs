import SwiftUI

struct CalendarScreen: View {
    @State private var viewModel: CalendarViewModel
    @Environment(AppContainer.self) private var container

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    init(viewModel: CalendarViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Görünüm", selection: $viewModel.scope) {
                    ForEach(CalendarViewModel.Scope.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                if viewModel.scope == .list {
                    eventList
                } else {
                    monthHeader
                    weekdayHeader
                    LazyVGrid(columns: columns, spacing: 4) {
                        ForEach(Array(viewModel.gridCells.enumerated()), id: \.offset) { _, cell in
                            if let cell { DayCellView(cell: cell) { viewModel.select(cell.date) } } else { Color.clear.frame(height: 46) }
                        }
                    }

                    Divider()
                    selectedDaySection
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .navigationTitle("Takvim")
        .toolbar {
            if viewModel.scope != .list {
                ToolbarItem(placement: .topBarTrailing) { Button("Bugün") { viewModel.goToToday() } }
            }
        }
        .refreshable { await viewModel.refresh() }
        .overlay { if viewModel.isLoadingInitially { ProgressView() } }
        .errorAlert($viewModel.errorMessage)
    }

    // MARK: Liste

    private var eventList: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            let groups = viewModel.dayGroups
            if groups.isEmpty && !viewModel.isLoadingInitially {
                Text("Yaklaşan etkinlik yok.").font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 12)
            }
            ForEach(groups) { group in
                Text(group.title).font(.headline).padding(.top, 4)
                ForEach(group.rows) { row in
                    NavigationLink(value: row.event) { EventRow(item: row) }.buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Ay başlığı

    private var monthHeader: some View {
        HStack {
            Button { viewModel.shiftMonth(-1) } label: { Image(systemName: "chevron.left") }
            Spacer()
            Text(viewModel.monthTitle).font(.title3.bold())
            Spacer()
            Button { viewModel.shiftMonth(1) } label: { Image(systemName: "chevron.right") }
        }
        .padding(.top, 4)
    }

    private var weekdayHeader: some View {
        HStack {
            ForEach(Array(viewModel.weekdaySymbols.enumerated()), id: \.offset) { _, s in
                Text(s).font(.caption.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: Seçili gün

    private var selectedDaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.selectedDayTitle).font(.headline)

            if viewModel.conflictGroupCount > 0 {
                NavigationLink {
                    DayTimelineView(viewModel: container.makeDayTimelineViewModel(day: viewModel.selectedDay, onlyMine: viewModel.onlyMine))
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(viewModel.conflictGroupCount) saat çakışması var").font(.subheadline.bold())
                            Text("Çakışan etkinlikleri gör ve birini seç").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            let rows = viewModel.dayRows
            if rows.isEmpty {
                Text(viewModel.emptyDayText).font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 12)
            } else {
                ForEach(rows) { row in
                    NavigationLink(value: row.event) { EventRow(item: row) }.buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Ay ızgarasındaki tek gün hücresi.
private struct DayCellView: View {
    let cell: CalendarViewModel.DayCell
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                Text("\(cell.number)")
                    .font(.subheadline.weight(cell.isToday || cell.isSelected ? .bold : .regular))
                    .foregroundStyle(cell.isSelected ? Color.white : (cell.isToday ? Color.accentColor : Color.primary))
                HStack(spacing: 2) {
                    ForEach(Array(cell.dotColorHexes.enumerated()), id: \.offset) { _, hex in
                        Circle().fill(cell.isSelected ? Color.white : hex.clubColor).frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(cell.isSelected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if cell.hasConflict {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.caption2).foregroundStyle(.red)
                        .background(Circle().fill(Color(.systemBackground)))
                        .offset(x: -2, y: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(cell.accessibilityLabel)
    }
}
