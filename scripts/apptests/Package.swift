// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "NepalKitAppTests",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "NepalKit", targets: ["NepalKit"]),
    ],
    dependencies: [
        .package(path: "../../NepalKitCore"),
        .package(path: "../../NepalKitStore"),
        .package(path: "../../NepalKitTools"),
    ],
    targets: [
        .target(
            name: "NepalKit",
            dependencies: [
                .product(name: "NepalKitCore", package: "NepalKitCore"),
                .product(name: "NepalKitStore", package: "NepalKitStore"),
                .product(name: "NepalKitTools", package: "NepalKitTools"),
            ],
            exclude: [
                "App/AppModels.swift",
                "App/NepalKitApp.swift",
                "Ask/FoundationModelsAskRouter.swift",
                "Calendar/AppleCalendar/EventKitCalendarSource.swift",
                "Reminders/UserNotificationScheduler.swift",
                "Assets.xcassets",
                "Info.plist",
                "NepalKit.entitlements",
                "Updates/SparkleUpdateService.swift",
            ],
            swiftSettings: [
                .defaultIsolation(MainActor.self),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableUpcomingFeature("InferIsolatedConformances"),
                .enableUpcomingFeature("MemberImportVisibility"),
            ]
        ),
        .testTarget(
            name: "NepalKitTests",
            dependencies: [
                "NepalKit",
                .product(name: "NepalKitCore", package: "NepalKitCore"),
                .product(name: "NepalKitStore", package: "NepalKitStore"),
                .product(name: "NepalKitTools", package: "NepalKitTools"),
            ],
            swiftSettings: [
                .defaultIsolation(MainActor.self),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableUpcomingFeature("InferIsolatedConformances"),
            ]
        ),
    ]
)
