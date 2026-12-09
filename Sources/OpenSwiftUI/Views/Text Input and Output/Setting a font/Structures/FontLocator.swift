//
// FontLocator.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Dec 08, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT
//

import Foundation

/// Finds font files: the operating system's default font, and fonts by name.
enum FontLocator {

    /// The file extensions tried for a font name.
    static let extensions = ["ttf", "otf", "ttc"]

    /// Where the default font lives on this operating system, best first.
    static var systemFontCandidates: [String] {
        #if os(Windows)
        let windows = ProcessInfo.processInfo.environment["WINDIR"] ?? "C:\\Windows"
        return ["\(windows)\\Fonts\\segoeui.ttf", "\(windows)\\Fonts\\arial.ttf"]
        #elseif os(macOS)
        return ["/System/Library/Fonts/SFNS.ttf", "/System/Library/Fonts/Helvetica.ttc", "/Library/Fonts/Arial.ttf"]
        #else
        return [
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
            "/usr/share/fonts/TTF/DejaVuSans.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
        ]
        #endif
    }

    /// The directories searched for fonts by name.
    static var defaultSearchDirectories: [URL] {
        var directories: [URL] = []
        #if os(Windows)
        let windows = ProcessInfo.processInfo.environment["WINDIR"] ?? "C:\\Windows"
        directories.append(URL(fileURLWithPath: "\(windows)\\Fonts"))
        #elseif os(macOS)
        directories += ["/System/Library/Fonts", "/Library/Fonts", NSHomeDirectory() + "/Library/Fonts"].map { URL(fileURLWithPath: $0) }
        #else
        directories += ["/usr/share/fonts", "/usr/local/share/fonts", NSHomeDirectory() + "/.fonts"].map { URL(fileURLWithPath: $0) }
        #endif
        if let resources = Bundle.main.resourceURL { directories.append(resources) }
        return directories
    }

    /// The first existing file of `candidates`.
    static func firstExisting(_ candidates: [String], fileManager: FileManager = .default) -> URL? {
        candidates.first { fileManager.fileExists(atPath: $0) }.map { URL(fileURLWithPath: $0) }
    }

    /// The default system font file, or `nil` if none of the usual places has one.
    static func systemFont(fileManager: FileManager = .default) -> URL? {
        firstExisting(systemFontCandidates, fileManager: fileManager)
    }

    /// The file of the font called `name`, looked up in `directories` (one level of subfolders is searched).
    static func custom(_ name: String, in directories: [URL] = defaultSearchDirectories, fileManager: FileManager = .default) -> URL? {
        for directory in directories {
            for candidate in [directory] + subdirectories(of: directory, fileManager: fileManager) {
                for ext in extensions {
                    let url = candidate.appendingPathComponent("\(name).\(ext)")
                    if fileManager.fileExists(atPath: url.path) { return url }
                }
            }
        }
        return nil
    }

    private static func subdirectories(of directory: URL, fileManager: FileManager) -> [URL] {
        let contents = (try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        return contents.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
    }

    /// The font file for a resolved font. The system font (an empty name, or "System") and unknown names fall back to the system font.
    static func locate(_ font: Font.Resolved, in directories: [URL] = defaultSearchDirectories) -> URL? {
        if !font.name.isEmpty, font.name != "System", let url = custom(font.name, in: directories) {
            return url
        }
        return systemFont()
    }
}
