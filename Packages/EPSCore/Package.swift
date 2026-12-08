// swift-tools-version:5.10
import PackageDescription

/// Platformaga bog'liq bo'lmagan mantiq: kontent modellari, FSRS takrorlash,
/// imtihon formati va ball hisoblash. UI yo'q, faqat Foundation.
let package = Package(
    name: "EPSCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "EPSCore", targets: ["EPSCore"]),
    ],
    targets: [
        .target(name: "EPSCore"),
        .testTarget(name: "EPSCoreTests", dependencies: ["EPSCore"]),
    ]
)
