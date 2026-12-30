import Exchange
import Model
import Storage
import SwiftUI
import UniformTypeIdentifiers

/// A copy of everything to take along, and a way to bring one in.
struct DataPage: View {
    @Environment(Library.self) private var library
    @State private var isMaking = false
    @State private var file: Made?
    @State private var picks = false
    @State private var trouble: String?
    @State private var arriving: Arriving?
    struct Made: Identifiable { let id = UUID(); let url: URL }
    struct Arriving: Identifiable { let id = UUID(); let parcel: Parcel; let plan: Parcel.Plan }

    var body: some View {
        let c = library.closet
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                Block("take it with you") {
                    Text("your clothes, days, washes and pictures in one file. it's a good backup, and it opens without this app: inside are a table for any spreadsheet, the pictures, and everything as plain text.").foregroundStyle(.quiet)
                    Text([Say.count(c.pieces.count, "piece"), Say.count(c.days.count, "day"), Say.count(c.washes.count, "wash", "washes")].joined(separator: ", ")).font(.serif(.title3))
                    Button(action: make) { if isMaking { ProgressView().tint(.onWalnut) } else { Text("share a copy") } }.buttonStyle(BigButton()).disabled(isMaking || c.pieces.isEmpty)
                }
                Block("bring a copy in") {
                    Text("choose a file from this app. you'll see what's in it before anything changes, and what you have here stays.").foregroundStyle(.quiet)
                    Button("choose a file") { picks = true }.buttonStyle(ChipButton())
                }
                if let trouble { Label(trouble, systemImage: "exclamationmark.triangle").foregroundStyle(.alert) }
            }
            .column().padding(.top, 8).padding(.bottom, 80)
        }
        .page().navigationTitle("your data")
        .sheet(item: $file) { ShareSheet(url: $0.url).ignoresSafeArea().presentationDetents([.medium, .large]) }
        .sheet(item: $arriving) { ArrivalSheet(parcel: $0.parcel, plan: $0.plan) }
        .fileImporter(isPresented: $picks, allowedContentTypes: [.zip, .json]) { r in
            guard case .success(let u) = r else { return }
            Task { await read(u) }
        }
        .task { if let p = Rehearsals.value("-import") { await read(URL(filePath: p)) } }
    }

    private func make() {
        isMaking = true; trouble = nil
        Task {
            defer { isMaking = false }
            let p = await library.parcel()
            // A copy that silently lacks something would be worse than none.
            if p.missingPictures > 0 { trouble = "\(Say.count(p.missingPictures, "picture")) couldn't be read, so the copy is without them." }
            let name = "\(Brand.name) \(Day.today).zip"
            let made: Result<URL, any Error> = await Task.detached {
                Result { let d = try p.file(), folder = URL.temporaryDirectory.appending(path: "copies"); try? FileManager.default.removeItem(at: folder); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); let u = folder.appending(path: name); try d.write(to: u, options: .atomic); return u }
            }.value
            switch made { case .success(let u): file = Made(url: u); case .failure(let e): trouble = e as? Parcel.Trouble == .tooBig ? "this closet is too large for one file." : "the copy couldn't be made. is the device full?" }
        }
    }
    private func read(_ u: URL) async {
        trouble = nil; let mine = library.closet
        let r: Result<Arriving, any Error> = await Task.detached {
            Result {
                let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
                if let n = try u.resourceValues(forKeys: [.fileSizeKey]).fileSize, n > Parcel.sizeLimit { throw Parcel.Trouble.tooBig }
                let p = try Parcel(file: Data(contentsOf: u, options: .mappedIfSafe)); return Arriving(parcel: p, plan: p.plan(into: mine))
            }
        }.value
        switch r {
        case .success(let a): arriving = a
        case .failure(let e):
            switch e as? Parcel.Trouble {
            case .notACloset: trouble = "that file isn't a copy from this app. nothing was changed."
            case .newerVersion: trouble = "that copy was made by a newer version of this app. update it first. nothing was changed."
            case .damaged: trouble = "that file is damaged. nothing was changed."
            case .tooBig: trouble = "that file is too large. nothing was changed."
            case nil: trouble = "that file couldn't be opened. nothing was changed."
            }
        }
    }
}

/// What a file would bring, before it does.
private struct ArrivalSheet: View {
    let parcel: Parcel, plan: Parcel.Plan
    @State private var takesTheirs = false
    @State private var isWorking = false
    @State private var trouble = false
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(plan.isEmpty ? "all of it is already here." : "this comes in").font(.serif(.title2))
                    let lines: [(ItemKind, String, String)] = [(.piece, "piece", "pieces"), (.outfit, "outfit", "outfits"), (.day, "day", "days"), (.wash, "wash", "washes"), (.trip, "trip", "trips")]
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(lines, id: \.0) { k, one, many in if plan.count(k) > 0 { Text("\(Say.count(plan.count(k), one, many)), new") } }
                        if !plan.joined.isEmpty { Text("\(Say.count(plan.joined.count, "day")) with something added") }
                        if plan.same > 0, !plan.isEmpty { Text("\(plan.same) already here and the same").foregroundStyle(.quiet) }
                        if parcel.unreadable > 0 { Text("\(Say.count(parcel.unreadable, "thing")) in the file can't be read and will be left out").foregroundStyle(.alert) }
                        if parcel.missingPictures > 0 { Text("\(Say.count(parcel.missingPictures, "picture")) aren't in the file. those pieces show their drawing.").foregroundStyle(.alert) }
                    }
                    let pieces = plan.new.compactMap { $0 as? Piece }.prefix(12)
                    if !pieces.isEmpty { ScrollView(.horizontal) { HStack(spacing: 10) { ForEach(Array(pieces)) { p in Group { if p.showsPhoto, let d = p.photo.flatMap({ parcel.pictures[$0.shown] }), let i = Pictures.image(d, side: 220) { Image(decorative: i, scale: 1).resizable().scaledToFit() } else { FittedPiece(piece: { var q = p; q.showsPhoto = false; return q }()) } }.frame(width: 58, height: 70) } }.padding(14) }.scrollIndicators(.hidden).background(.field, in: .rect(cornerRadius: 18)) }
                    if !plan.different.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("\(Say.count(plan.different.count, "thing")) here \(plan.different.count == 1 ? "is" : "are") different in the file:").foregroundStyle(.quiet)
                            Picker("which stays", selection: $takesTheirs) { Text("keep what's here").tag(false); Text("take the file's").tag(true) }.pickerStyle(.segmented)
                        }
                    }
                    if trouble { Text("that couldn't be saved. nothing was changed.").foregroundStyle(.alert) }
                }
                .column().padding(.vertical, 16)
            }
            .page().navigationTitle("a copy").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { dismiss() } } }
            .safeAreaInset(edge: .bottom) { Button(plan.isEmpty ? "done" : "bring it in", action: take).buttonStyle(BigButton()).disabled(isWorking).column().padding(.vertical, 10) }
        }
        .tint(.ink).presentationDetents([.medium, .large])
    }
    private func take() {
        if plan.isEmpty { dismiss(); return }
        isWorking = true
        Task { if await library.take(parcel, takingTheirs: takesTheirs) { dismiss() } else { trouble = true }; isWorking = false }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ c: UIActivityViewController, context: Context) {}
}
