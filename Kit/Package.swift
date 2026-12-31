// swift-tools-version: 6.2
import PackageDescription

// Everything that isn't a screen. It builds and tests on a Mac in seconds.
let package = Package(
    name: "Kit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [.library(name: "Kit", targets: ["Model", "Drawings", "Storage", "Exchange", "Rows"])],
    targets: [
        .target(name: "Model"),
        .target(name: "Drawings", dependencies: ["Model"]),
        .target(name: "Storage", dependencies: ["Model"]),
        .target(name: "Exchange", dependencies: ["Model", "Storage"]),
        // Rows of buttons. Here and not in the app, so that a test can lay them out.
        .target(name: "Rows"),
        // Draws sheets of clothes, the icons and the names picture on the Mac: tools/draw.sh
        .executableTarget(name: "drawsheet", dependencies: ["Model", "Drawings", "Exchange"]),
        .testTarget(name: "ModelTests", dependencies: ["Model"]),
        .testTarget(name: "DrawingsTests", dependencies: ["Drawings", "Model"]),
        .testTarget(name: "RowsTests", dependencies: ["Rows", "Drawings", "Model"]),
        .testTarget(name: "StorageTests", dependencies: ["Storage", "Model"]),
        .testTarget(name: "ExchangeTests", dependencies: ["Exchange", "Model", "Storage", "Drawings"]),
    ]
)
