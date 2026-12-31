import Exchange
import Model
import PhotosUI
import Rows
import SwiftUI

/// Turns a photo into a piece away from the screen, so that the app stays quick.
enum PhotoWork {
    struct Found: Identifiable, Sendable {
        let id = UUID()
        var piece: Piece
        var photo: Photo { piece.photo! }
        var pictures: [UUID: Data]
        var things: Int
        /// Whether its kind was recognized, or is only a start.
        var isGuessed: Bool
        /// The photo as it came, to take it apart.
        var source: Data?
    }
    static func look(_ d: Data) async -> Found? { await Task.detached(priority: .userInitiated) { Seeing.look(at: d).map { found($0, source: $0.things > 1 ? d : nil) } }.value }
    static func split(_ d: Data) async -> [Found] { await Task.detached(priority: .userInitiated) { Seeing.split(d).map { found($0, source: nil) } }.value }

    nonisolated private static func found(_ s: Seeing.Seen, source: Data?) -> Found {
        let original = UUID(), cut = s.cutout.map { $0 == s.original ? original : UUID() }
        var p = Piece(s.kind ?? .other, colors: s.colors.isEmpty ? nil : s.colors); p.showsPhoto = true
        p.photo = Photo(original: original, cutout: cut, aspect: Pictures.aspect(s.original), cutoutAspect: s.cutout.flatMap(Pictures.aspect))
        var all = [original: s.original]; if let cut { all[cut] = s.cutout }
        return Found(piece: p, pictures: all, things: s.things, isGuessed: s.kind != nil, source: source)
    }
}

/// The camera and the photo library, as two buttons.
struct PhotoButtons: View {
    let label: String
    var limit: Int
    @Binding var isWorking: Bool
    let take: ([Data]) async -> Void
    @State private var chosen: [PhotosPickerItem] = []
    @State private var usesCamera = false
    @State private var picksFiles = false
    var body: some View {
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            Button("camera", systemImage: "camera") { usesCamera = true }.buttonStyle(ChipButton()).disabled(isWorking)
                .fullScreenCover(isPresented: $usesCamera) { Camera { d in isWorking = true; Task { await take([d]); isWorking = false } }.ignoresSafeArea() }
        }
        PhotosPicker(selection: $chosen, maxSelectionCount: limit, matching: .images, preferredItemEncoding: .current) { Label(label, systemImage: "photo.on.rectangle") }.buttonStyle(ChipButton()).disabled(isWorking)
            .onChange(of: chosen) { _, items in
                guard !items.isEmpty else { return }
                isWorking = true; chosen = []
                Task { for i in items { if let d = try? await i.loadTransferable(type: Data.self) { await take([d]) } }; isWorking = false }
            }
        Button("files", systemImage: "folder") { picksFiles = true }.buttonStyle(ChipButton()).disabled(isWorking).accessibilityHint("chooses pictures from files")
            .fileImporter(isPresented: $picksFiles, allowedContentTypes: [.image], allowsMultipleSelection: limit > 1) { r in
                guard case .success(let all) = r, !all.isEmpty else { return }
                // What can't be read counts as a picture that couldn't be read, so nothing goes missing in silence.
                isWorking = true; Task { for u in all.prefix(limit) { await take([await Self.read(u) ?? Data()]) }; isWorking = false }
            }
        if isWorking { ProgressView().frame(width: 44, height: 44) }
    }
    /// A file may still have to come from iCloud, so the system is asked for it.
    @concurrent private static func read(_ u: URL) async -> Data? {
        let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
        var d: Data?; NSFileCoordinator().coordinate(readingItemAt: u, error: nil) { d = try? Data(contentsOf: $0) }; return d
    }
}

private struct Camera: UIViewControllerRepresentable {
    let done: (Data) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController { let c = UIImagePickerController(); c.sourceType = .camera; c.delegate = context.coordinator; return c }
    func updateUIViewController(_ c: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: Camera
        init(_ p: Camera) { parent = p }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let d = (info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.92) { parent.done(d) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

/// Many photos at once. The app suggests what each one is, and everything is hung up together.
struct PhotoAdd: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @State private var found: [PhotoWork.Found] = []
    @State private var isWorking = false
    @State private var isLeaving = false
    @State private var trouble = 0
    @State private var asksKinds = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if found.isEmpty, !isWorking {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("many at once").font(.serif(.largeTitle))
                            Text("lay a piece on the bed or the floor and take a photo. you can choose up to thirty together, and photos from a shop work too. the background goes away here on your device, and each piece gets a color and a kind for you to check. pictures without a background, such as a png, stay as they are.").foregroundStyle(.quiet)
                            Text("several pieces in one photo? leave some floor between them, then take the photo apart.").foregroundStyle(.quiet)
                        }.padding(.vertical, 10)
                    }
                    FlowRow { PhotoButtons(label: found.isEmpty ? "choose photos" : "more photos", limit: 30, isWorking: $isWorking, take: take); Button("draw instead", systemImage: "scribble") { if found.isEmpty { navigator.cover = .add } else { isLeaving = true } }.buttonStyle(ChipButton()) }
                    if trouble > 0 { Text("\(Say.count(trouble, "photo")) couldn't be read.").foregroundStyle(.alert) }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 158, maximum: 230), spacing: 12)], spacing: 12) { ForEach($found) { $f in card($f) } }
                }
                .column(900).padding(.vertical, 12)
            }
            .page().navigationTitle(found.isEmpty ? "" : Say.count(found.count, "piece")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { if found.isEmpty { dismiss() } else { isLeaving = true } } } }
            .safeAreaInset(edge: .bottom) { if !found.isEmpty { Button(found.count == 1 ? "hang it up" : "hang up all \(found.count)", action: { if found.contains(where: { !$0.isGuessed }) { asksKinds = true } else { save() } }).buttonStyle(BigButton()).disabled(isWorking)
                .confirmationDialog("the kind of \(Say.count(found.count { !$0.isGuessed }, "piece")) isn't known yet", isPresented: $asksKinds, titleVisibility: .visible) { Button("i'll choose") {}; Button("hang them up without", action: save) } message: { Text("the kind decides where a piece hangs and when it needs a wash. you can also choose it later.") }.column().padding(.vertical, 10).background(.paper) } }
            .confirmationDialog("leave these \(found.count)?", isPresented: $isLeaving, titleVisibility: .visible) { Button("don't keep them", role: .destructive) { dismiss() }; Button("hang them up", action: save) }
        }
        .tint(.ink).interactiveDismissDisabled(!found.isEmpty).onAppear { Rehearsals.photos { d in Task { isWorking = true; for x in d { await take([x]) }; isWorking = false } } }
    }

    private func card(_ f: Binding<PhotoWork.Found>) -> some View {
        let x = f.wrappedValue
        return VStack(spacing: 8) {
            ZStack { if let d = x.pictures[x.photo.shown], let i = UIImage(data: d) { Image(uiImage: i).resizable().scaledToFit().padding(12) } }
                .frame(maxWidth: .infinity).frame(height: 170)
                .overlay(alignment: .topTrailing) { Button("leave it out", systemImage: "xmark") { withAnimation { found.removeAll { $0.id == x.id } } }.labelStyle(.iconOnly).font(.footnote.weight(.bold)).frame(width: 44, height: 44) }
                .overlay(alignment: .topLeading) { HStack(spacing: -6) { ForEach(Array(x.piece.colors.prefix(2).enumerated()), id: \.offset) { _, t in Circle().fill(Color(t)).strokeBorder(Theme.paper, lineWidth: 1.5).frame(width: 20, height: 20) } }.padding(12).accessibilityLabel(x.piece.color.name) }
            VStack(spacing: 6) {
                KindMenu(kind: Binding(get: { x.piece.type }, set: { k in f.wrappedValue.piece.become(k); f.wrappedValue.isGuessed = true }), isKnown: x.isGuessed)
                if x.source != nil { Button("take apart (\(x.things))", systemImage: "scissors") { split(x) }.font(.footnote).frame(minHeight: 44) }
            }
            .padding(.bottom, 10)
        }
        .background(.field, in: .rect(cornerRadius: 20))
    }

    private func take(_ all: [Data]) async { for d in all { if let f = await PhotoWork.look(d) { withAnimation { found.append(f) } } else { trouble += 1 } } }
    private func split(_ f: PhotoWork.Found) {
        guard let d = f.source else { return }
        isWorking = true
        Task { let parts = await PhotoWork.split(d); if let i = found.firstIndex(where: { $0.id == f.id }), parts.count > 1 { withAnimation { found.replaceSubrange(i...i, with: parts) } }; isWorking = false }
    }
    private func save() {
        var pictures: [UUID: Data] = [:]; for f in found { pictures.merge(f.pictures) { $1 } }
        library.save(found.enumerated().map { n, f in var p = f.piece; p.created = .now.addingTimeInterval(Double(n) / 1000); return p }, pictures: pictures, saying: "\(Say.count(found.count, "piece")) hung up"); dismiss()
    }
}
