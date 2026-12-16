// swift-tools-version: 6.2
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import PackageDescription

let package = Package(
    name: "NepalKitMCP",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "NepalKitMCP", targets: ["NepalKitMCP"]),
    ],
    dependencies: [
        .package(path: "../NepalKitCore"),
        .package(path: "../NepalKitTools"),
    ],
    targets: [
        .target(
            name: "NepalKitMCP",
            dependencies: [
                .product(name: "NepalKitCore", package: "NepalKitCore"),
                .product(name: "NepalKitTools", package: "NepalKitTools"),
            ]
        ),
        .executableTarget(name: "nepalkit-mcp", dependencies: ["NepalKitMCP"]),
        .testTarget(
            name: "NepalKitMCPTests",
            dependencies: [
                "NepalKitMCP",
                .product(name: "NepalKitCore", package: "NepalKitCore"),
            ]
        ),
    ]
)
