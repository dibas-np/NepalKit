// swift-tools-version: 6.2
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import PackageDescription

let package = Package(
    name: "NepalKitTools",
    platforms: [.macOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "NepalKitTools", targets: ["NepalKitTools"]),
    ],
    dependencies: [
        .package(path: "../NepalKitCore"),
        .package(path: "../NepalKitStore"),
    ],
    targets: [
        .target(
            name: "NepalKitTools",
            dependencies: [
                .product(name: "NepalKitCore", package: "NepalKitCore"),
                .product(name: "NepalKitStore", package: "NepalKitStore"),
            ]
        ),
        .testTarget(
            name: "NepalKitToolsTests",
            dependencies: [
                "NepalKitTools",
                .product(name: "NepalKitCore", package: "NepalKitCore"),
            ]
        ),
    ]
)
