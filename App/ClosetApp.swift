import Exchange
import Model
import SwiftUI

@main
struct ClosetApp: App {
    @State private var library = Library()
    @State private var preferences = Preferences()
    @State private var navigator = Navigator()

    init() { Rehearsals.prepare(); Titles.dress() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .littleCommonsIntro()
                .environment(library).environment(preferences).environment(navigator)
                .preferredColorScheme(preferences.look.scheme)
                .task { await library.open(at: Rehearsals.libraryURL); await Rehearsals.run(library: library, navigator: navigator, preferences: preferences) }
        }
    }
}

/// Where the person is, and what covers the screen.
@Observable final class Navigator {
    enum Tab: String { case today, closet, wash, diary, settings }
    enum Place: Hashable { case piece(UUID), shelf(Shelf), day(Day), trip(UUID), wash(UUID), resting, gone, wears, data, help, privacy }
    enum Cover: Identifiable {
        case add, photos, edit(Piece), basket, outfit(Outfit?), trip(Trip?), packing(UUID), leave(UUID), lend(UUID)
        var id: String { switch self { case .add: "add"; case .photos: "photos"; case .edit(let p): "edit\(p.id)"; case .basket: "basket"; case .outfit(let o): "outfit\(o?.id.uuidString ?? "")"; case .trip(let t): "trip\(t?.id.uuidString ?? "")"; case .packing(let i): "pack\(i)"; case .leave(let i): "leave\(i)"; case .lend(let i): "lend\(i)" } }
    }
    var tab = Tab.today
    var paths: [Tab: NavigationPath] = [:]
    var cover: Cover?
    /// What the closet shows: clothes, outfits or trips.
    var section = ClosetScreen.Section.clothes
    /// Goes up at midnight and whenever the app comes back, so that "today" is always today.
    var today = Day.today

    func path(_ t: Tab) -> Binding<NavigationPath> { Binding(get: { self.paths[t] ?? NavigationPath() }, set: { self.paths[t] = $0 }) }
    /// Shows a page in the tab that is open.
    func open(_ p: Place) { var path = paths[tab] ?? NavigationPath(); path.append(p); paths[tab] = path }
}

struct RootView: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.scenePhase) private var phase

    var body: some View {
        @Bindable var navigator = navigator
        TabView(selection: $navigator.tab) {
            Tab("today", systemImage: "sun.max", value: Navigator.Tab.today) { stack(.today) { TodayScreen() } }
            Tab("closet", systemImage: "hanger", value: Navigator.Tab.closet) { stack(.closet) { ClosetScreen() } }
            Tab("wash", systemImage: "drop", value: Navigator.Tab.wash) { stack(.wash) { WashScreen() } }.badge(library.closet.washing.isEmpty ? 0 : library.closet.washing.count)
            Tab("diary", systemImage: "calendar", value: Navigator.Tab.diary) { stack(.diary) { DiaryScreen() } }
            Tab("settings", systemImage: "gearshape", value: Navigator.Tab.settings) { stack(.settings) { SettingsScreen() } }
        }
        .tabViewStyle(.sidebarAdaptable).tint(.walnut)
        .overlay(alignment: .bottom) { NoticeBar().padding(.bottom, 58) }
        .sheet(item: $navigator.cover) { c in
            CoverView(cover: c).overlay(alignment: .bottom) { NoticeBar().padding(.bottom, 70) }
        }
        .onChange(of: phase) { if phase == .active { navigator.today = .today } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in navigator.today = .today }
    }

    private func stack(_ tab: Navigator.Tab, @ViewBuilder _ root: () -> some View) -> some View {
        NavigationStack(path: navigator.path(tab)) {
            root().navigationDestination(for: Navigator.Place.self) { p in
                switch p {
                case .piece(let id): PiecePage(id: id)
                case .shelf(let s): ShelfPage(shelf: s)
                case .day(let d): DayPage(day: d)
                case .trip(let id): TripPage(id: id)
                case .wash(let id): WashPage(id: id)
                case .resting: RestingPage()
                case .gone: GonePage()
                case .wears: WearsPage()
                case .data: DataPage()
                case .help: HelpPage()
                case .privacy: PrivacyPage()
                }
            }
        }
        .tint(.ink)
    }
}

private struct CoverView: View {
    let cover: Navigator.Cover
    @Environment(Library.self) private var library
    var body: some View {
        switch cover {
        case .add: AddScreen()
        case .photos: PhotoAdd()
        case .edit(let p): PieceEditor(piece: p)
        case .basket: PiecePicker(title: "into the basket", done: "put in the basket", choices: library.closet.present.filter { let s = library.closet.state($0); return s != .basket && s != .lent }) { ids in library.change("\(Say.count(ids.count, "piece")) in the basket") { $0.toBasket(ids) } }
        case .outfit(let o): OutfitEditor(outfit: o)
        case .trip(let t): TripEditor(trip: t)
        case .packing(let id): PiecePicker(title: "what comes along", done: "take these", chosen: library.closet.trips.first { $0.id == id }?.pieces.map(\.piece) ?? [], allowsNone: true, choices: library.closet.present) { ids in
            library.change { c in guard var t = c.trips.first(where: { $0.id == id }) else { return .init() }; let old = t.pieces; t.pieces = old.filter { ids.contains($0.piece) } + ids.filter { i in !old.contains { $0.piece == i } }.map { .init(piece: $0) }; return .init(changed: [t]) } }
        case .leave(let id): if let p = library.closet.piece(id) { LeaveSheet(piece: p) }
        case .lend(let id): if let p = library.closet.piece(id) { LendSheet(piece: p) }
        }
    }
}

/// Who made it, small in the corner of the first screen. It opens the website.
struct CornerMark: View {
    @ScaledMetric(relativeTo: .footnote) private var bird = 13.0
    var body: some View {
        Link(destination: Brand.site) {
            HStack(spacing: 7) {
                LittleCommonsBird().stroke(style: StrokeStyle(lineWidth: bird * LittleCommonsBird.line, lineCap: .round, lineJoin: .round)).frame(width: bird * LittleCommonsBird.aspect, height: bird).environment(\.layoutDirection, .leftToRight)
                Text("by little commons").font(.footnote).fixedSize()
            }
            .foregroundStyle(.quiet).frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        // It always shows, so at the largest text sizes it must not push the title away.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore).accessibilityLabel("by little commons").accessibilityHint("opens the browser").accessibilityAddTraits(.isLink)
    }
}
