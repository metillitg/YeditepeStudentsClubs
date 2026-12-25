import SwiftUI

/// Bir günün saatlik görünümü. Çakışan etkinlikler yan yana sütunlarda gösterilir;
/// altındaki kartlardan öğrenci hangisine gideceğini seçebilir.
struct DayTimelineView: View {
    @State private var viewModel: DayTimelineViewModel

    private let hourHeight: CGFloat = 64
    private let gutter: CGFloat = 46

    init(viewModel: DayTimelineViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                timeline
                let cards = viewModel.conflictCards
                if cards.isEmpty {
                    Label("Bu gün çakışma yok.", systemImage: "checkmark.seal").foregroundStyle(.secondary)
                } else {
                    Text("Çakışmalar").font(.title3.bold())
                    ForEach(cards) { conflictCard($0) }
                }
            }
            .padding(16)
        }
        .errorAlert($viewModel.error)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Zaman çizelgesi

    private var timeline: some View {
        let hours = viewModel.hours
        let first = viewModel.firstHour
        let height = CGFloat(hours.count - 1) * hourHeight
        return ZStack(alignment: .topLeading) {
            ForEach(hours, id: \.self) { h in
                let y = CGFloat(h - first) * hourHeight
                Text(viewModel.hourLabel(h)).font(.caption2).foregroundStyle(.secondary)
                    .frame(width: gutter - 6, alignment: .trailing).offset(y: y - 6)
                Rectangle().fill(Color(.separator).opacity(0.5)).frame(height: 0.5).padding(.leading, gutter).offset(y: y)
            }
            GeometryReader { geo in
                let width = geo.size.width - gutter
                ForEach(viewModel.blocks) { block($0, availableWidth: width) }
            }
        }
        .frame(height: height + 8)
    }

    private func block(_ b: DayTimelineViewModel.Block, availableWidth: CGFloat) -> some View {
        let colWidth = availableWidth / CGFloat(b.columns)
        let y = CGFloat(b.topHours) * hourHeight
        let h = max(CGFloat(b.durationHours) * hourHeight, 30)
        return NavigationLink(value: b.event) {
            VStack(alignment: .leading, spacing: 2) {
                Text(b.event.title).font(.caption.bold()).lineLimit(2)
                Text(b.clubName).font(.caption2).lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(6)
            .frame(width: colWidth - 3, height: h, alignment: .topLeading)
            .background(b.clubColorHex.clubColor.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if b.isGoing { Image(systemName: "checkmark.circle.fill").foregroundStyle(.white).padding(4) }
            }
        }
        .buttonStyle(.plain)
        .offset(x: gutter + colWidth * CGFloat(b.column), y: y)
    }

    // MARK: Çakışma kartı

    private func conflictCard(_ card: DayTimelineViewModel.ConflictCard) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("\(card.members.count) etkinlik çakışıyor", systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.orange)
                ForEach(card.members) { m in
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 2).fill(m.clubColorHex.clubColor).frame(width: 4, height: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.event.title).font(.subheadline.weight(.semibold))
                            Text("\(m.clubName) · \(m.rangeText)").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if m.isGoing {
                            Label("Seçildi", systemImage: "checkmark").font(.caption.bold()).foregroundStyle(.green)
                        } else if m.event.isFull {
                            Text("Kota dolu").font(.caption.bold()).foregroundStyle(.red)
                        } else {
                            Button("Bunu seç") { Task { await viewModel.choose(m, in: card) } }
                                .buttonStyle(.borderedProminent).controlSize(.small)
                        }
                    }
                }
            }
        }
    }
}
