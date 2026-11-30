// swift-tools-version: 5.9
//
//  Package.swift
//  GtrBoard
//
//  SwiftPM manifest. BoardCore is a pure DSP/model library (no Core Audio,
//  no AppKit) so the whole signal chain can be unit-tested headlessly.
//  The GtrBoard target contains the app, the low-latency audio engine and
//  the SwiftUI interface. GtrBoardSelfTest is a standalone test harness
//  because the Command Line Tools do not ship XCTest.
//
import PackageDescription

let package = Package(
    name: "GtrBoard",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "GtrBoard", targets: ["GtrBoard"])
    ],
    targets: [
        .target(
            name: "NAMBridge",
            exclude: ["Vendor/README.md"],
            cxxSettings: [
                .headerSearchPath("Vendor/Dependencies/eigen"),
                .headerSearchPath("Vendor/Dependencies/nlohmann"),
                .define("EIGEN_MPL2_ONLY"),
                .define("NAM_ENABLE_A2_FAST")
            ]
        ),
        .target(
            name: "BoardCore",
            dependencies: ["NAMBridge"],
            path: "Sources/BoardCore",
            resources: [.copy("IRs"), .copy("NAMNotices")]
        ),
        .executableTarget(
            name: "GtrBoard",
            dependencies: ["BoardCore"],
            path: "Sources/GtrBoard"
        ),
        .executableTarget(
            name: "GtrBoardSelfTest",
            dependencies: ["BoardCore"],
            path: "Tests/GtrBoardSelfTest"
        )
    ],
    cxxLanguageStandard: .cxx20
)
