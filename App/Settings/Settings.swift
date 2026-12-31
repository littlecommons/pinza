import Model
import Rows
import SwiftUI

struct SettingsScreen: View {
    @Environment(Library.self) private var library
    @Environment(Preferences.self) private var preferences
    var body: some View {
        @Bindable var preferences = preferences
        let gone = library.closet.pieces.count { $0.gone != nil }
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                VStack(spacing: 0) {
                    link("wears before a wash", "", .wears)
                    link("left the closet", "\(gone)", .gone)
                    link("your data", "", .data)
                    CurrencyRow()
                }
                if let step = library.steps.last {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("the last change").font(.serif(.title3)).accessibilityAddTraits(.isHeader); Text(step.text).foregroundStyle(.quiet)
                        Button("undo it", systemImage: "arrow.uturn.backward") { library.undoLast() }.buttonStyle(ChipButton())
                    }
                }
                Block("look") { Picker("look", selection: $preferences.look) { ForEach(Preferences.Look.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented) }
                VStack(spacing: 0) { link("help", "", .help); link("privacy", "", .privacy) }
                LittleCommonsSection()
            }
            .column().padding(.top, 8).padding(.bottom, 90)
        }
        .page().navigationTitle("settings")
    }
    private func link(_ name: String, _ value: String, _ place: Navigator.Place) -> some View { NavigationLink(value: place) { LinkLabel(name: name, value: value) }.buttonStyle(.plain) }
}

private struct CurrencyRow: View {
    @Environment(Library.self) private var library
    private static let usual = ["EUR", "USD", "GBP", "MXN", "COP", "ARS", "CLP", "PEN", "UYU", "BRL", "CHF", "CAD", "AUD", "NZD", "SEK", "NOK", "DKK", "PLN", "CZK", "JPY", "INR"]
    var body: some View {
        let own = Locale.current.currency?.identifier, all = ([own, library.currency].compactMap { $0 } + Self.usual).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        HStack {
            Text("currency"); Spacer(minLength: 12)
            Menu { Picker("currency", selection: Binding(get: { library.currency }, set: { v in library.change { c in var s = c.setup; s.currency = v; return .init(changed: [s]) } })) { ForEach(all, id: \.self) { c in Text("\(c.lowercased()) \((Locale.current.localizedString(forCurrencyCode: c) ?? "").lowercased())").tag(c) } } } label: { HStack(spacing: 6) { Text(library.currency.lowercased()); Image(systemName: "chevron.up.chevron.down").font(.caption) }.foregroundStyle(.quiet).frame(minHeight: 44) }.accessibilityLabel("currency, \(library.currency.lowercased())")
        }
        .frame(minHeight: 52).overlay(alignment: .bottom) { Hair() }
    }
}

/// How often each kind is worn before it needs a wash. One change goes for all pieces that have no number of their own.
struct WearsPage: View {
    @Environment(Library.self) private var library
    var body: some View {
        let c = library.closet, here = Set(c.present.map(\.type))
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                Text("a start for each kind. a piece can have its own number on its page.").foregroundStyle(.quiet)
                ForEach(Shelf.allCases, id: \.self) { s in
                    let kinds = Kind.allCases.filter { $0.group == s }.sorted { here.contains($0) && !here.contains($1) }
                    Block(s.name) { VStack(spacing: 0) { ForEach(kinds) { row($0) } } }
                }
                if !c.setup.washAfter.isEmpty { Button("everything back to the start") { library.change("back to the start") { c in var s = c.setup; s.washAfter = [:]; return .init(changed: [s]) } }.buttonStyle(ChipButton()) }
            }
            .column().padding(.top, 8).padding(.bottom, 80)
        }
        .page().navigationTitle("wears before a wash")
    }
    private func row(_ k: Kind) -> some View {
        WearsStepper(name: k.plural, value: Binding(get: { library.closet.setup.wears(for: k) ?? 0 }, set: { n in
            library.change { c in var s = c.setup; s.washAfter[k.rawValue] = n == k.usualWears ?? 0 ? nil : n; return .init(changed: [s]) }
        })).frame(minHeight: 56).overlay(alignment: .bottom) { Hair() }
    }
}

/// The people behind it, and the other apps. The links go to the website, so new App Store pages need no update here.
private struct LittleCommonsSection: View {
    private static let apps: [(name: String, line: String, page: String, logo: ImageResource, isRounded: Bool)] = [
        ("demora", "makes changes to your screen-time rules wait", "demora", .demoraLogo, true), ("dian", "a paper-like journal for your days", "dian", .dianLogo, true),
        ("ladera", "a coffee guide to follow while you pour", "ladera", .laderaLogo, false), ("dot remote", "your coffee scale on one calm screen", "dot-remote", .dotRemoteLogo, false),
        ("so la", "learn to read sheet music", "so-la", .soLaLogo, false), ("abcdash", "how fast can you type the alphabet?", "abcdash", .abcdashLogo, false),
        ("roce", "a racing game where the walls make you faster", "roce", .roceLogo, false),
    ]
    @ScaledMetric(relativeTo: .headline) private var bird = 17.0
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Link(destination: Brand.site) {
                HStack(spacing: 9) {
                    LittleCommonsBird().stroke(style: StrokeStyle(lineWidth: bird * LittleCommonsBird.line, lineCap: .round, lineJoin: .round)).frame(width: bird * LittleCommonsBird.aspect, height: bird).environment(\.layoutDirection, .leftToRight).accessibilityHidden(true)
                    Text("by little commons").font(.serif(.title3))
                }
                .frame(minHeight: 44)
            }
            Text("free apps without ads, accounts or tracking. the code is open.").foregroundStyle(.quiet)
            Text("also by little commons").font(.headline).padding(.top, 8).accessibilityAddTraits(.isHeader)
            ForEach(Self.apps, id: \.page) { a in
                Link(destination: Brand.site.appending(path: a.page + "/")) {
                    HStack(spacing: 14) {
                        Image(a.logo).resizable().interpolation(.high).frame(width: 48, height: 48).clipShape(.rect(cornerRadius: a.isRounded ? 0 : 11)).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) { Text(a.name).font(.headline); Text(a.line).font(.footnote).foregroundStyle(.quiet) }.multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 56).contentShape(.rect)
                }
                .accessibilityHint("opens the browser")
            }
            FlowRow(spacing: 10) { Link("littlecommons.org", destination: Brand.site); Link("write to us", destination: Brand.mail); Link("source code", destination: Brand.source) }.buttonStyle(ChipButton()).padding(.top, 6)
            Text("\(Brand.name) \(Brand.version)").font(.footnote).foregroundStyle(.quiet)
        }
        .foregroundStyle(.ink)
    }
}

struct HelpPage: View {
    private static let parts: [(String, String)] = [
        ("starting", "you don't have to add everything. start with what you wear this week, and add a piece when you put it on. after a month most of your closet is here."),
        ("adding quickly", "drawing: choose what is nearest, change what is different, and hang it up. a touch on it opens that part. photos: choose many at once, and check the kinds the app suggests. several pieces in one photo can be taken apart."),
        ("drawing anything", "touch a part of the drawing, such as a sleeve or the collar, to change its shape, color, fabric or pattern. add words, a number, shapes or your own lines under prints. by hand, pull the points until it looks like yours. the arrow in the corner takes back a step."),
        ("photo or drawing", "each piece can have both. change it on its page, whenever you like."),
        ("what you wore", "on today, touch what you're wearing. touch again to take it off. the days above let you fill in one you forgot."),
        ("outfits", "wear some pieces, then save them as an outfit. next time the whole of it is one touch."),
        ("washing", "each piece counts its wears since the last wash. a t-shirt needs a wash after one, jeans after several. change it in settings for a kind, or on the piece. 0 is never."),
        ("the small drop", "it hangs on a piece that needs a wash. a filled drop means that it's in the basket."),
        ("loads", "the app sorts by color and by what the care label says. touch a piece to leave it out. it can't see a label you haven't written down, so check before you wash something for the first time."),
        ("on the line", "what's in the wash hangs on the line. touch it when it's back, or bring everything back at once."),
        ("several of the same", "seven alike pairs of socks can be one piece with the number seven. they need a wash when all of them are worn."),
        ("letting go", "say that a piece left the closet when you give it away or sell it. its days stay in the diary. deleting forgets it everywhere."),
        ("mistakes", "after a change there's an undo at the bottom for a moment. in settings you can undo the last changes one after the other, until the app is closed. days, washes and pieces can also be changed later."),
        ("numbers", "they count only what you wrote down. price for each wear is the price divided by the times worn."),
    ]
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(Self.parts, id: \.0) { p in VStack(alignment: .leading, spacing: 6) { Text(p.0).font(.serif(.title3)).accessibilityAddTraits(.isHeader); Text(p.1) } }
                Link("ask us", destination: Brand.mail).buttonStyle(ChipButton())
            }
            .column().padding(.top, 8).padding(.bottom, 80)
        }
        .page().navigationTitle("help")
    }
}

struct PrivacyPage: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("your closet stays on your device.").font(.serif(.title))
                Text("there's no account, no ads and no tracking. the app never connects to the internet. only a link that you touch opens your browser or mail.")
                Text("photos are made smaller, and the place where they were taken is removed before they're kept. the background is cut away on the device. the camera is only used when you take a picture, and the app sees only the photos and files you choose.")
                Text("a file leaves the app only when you share it. your device's own backup may include the app's data, as with any app.")
                Text("deleting the app deletes your closet, so share a copy first if you want to keep it.")
                Link("ask about your data", destination: Brand.privacyMail).buttonStyle(ChipButton())
            }
            .column().padding(.top, 8).padding(.bottom, 80)
        }
        .page().navigationTitle("privacy")
    }
}
