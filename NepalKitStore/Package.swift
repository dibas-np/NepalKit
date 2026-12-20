// swift-tools-version: 6.2
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import PackageDescription

let package = Package(
    name: "NepalKitStore",
    platforms: [.macOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "NepalKitStore", targets: ["NepalKitStore"]),
    ],
    dependencies: [
        .package(path: "../NepalKitCore"),
    ],
    targets: [
        .target(
            name: "NepalKitStore",
            dependencies: [.product(name: "NepalKitCore", package: "NepalKitCore")]
        ),
        .testTarget(
            name: "NepalKitStoreTests",
            dependencies: [
                "NepalKitStore",
                .product(name: "NepalKitCore", package: "NepalKitCore"),
            ]
        ),
    ]
)
