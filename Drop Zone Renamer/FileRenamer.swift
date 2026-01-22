import Foundation

struct RenameResult {
    let success: Bool
    let count: Int
    let error: String?
}

struct FileRenamer {

    static func generatePreviews(
        files: [URL],
        prefix: String,
        counterStyle: CounterStyle,
        keepOriginalName: Bool
    ) -> [RenamePreview] {

        var previews: [RenamePreview] = []
        var usedNames: Set<String> = []

        // Collect existing filenames in directories to check collisions
        var existingFiles: Set<String> = []
        for file in files {
            let directory = file.deletingLastPathComponent()
            if let contents = try? FileManager.default.contentsOfDirectory(atPath: directory.path) {
                existingFiles.formUnion(contents)
            }
        }

        for (index, url) in files.enumerated() {
            let originalName = url.lastPathComponent
            let ext = url.pathExtension
            let nameWithoutExt = url.deletingPathExtension().lastPathComponent
            let directory = url.deletingLastPathComponent()

            // Build new name
            let counter = counterStyle.format(index + 1)
            var baseName: String

            if keepOriginalName {
                baseName = "\(prefix)\(counter)_\(nameWithoutExt)"
            } else {
                baseName = "\(prefix)\(counter)"
            }

            // Add extension
            var newName = ext.isEmpty ? baseName : "\(baseName).\(ext)"

            // Handle collisions
            newName = resolveCollision(
                name: newName,
                existingFiles: existingFiles,
                usedNames: usedNames,
                originalName: originalName
            )

            usedNames.insert(newName)

            let newURL = directory.appendingPathComponent(newName)

            previews.append(RenamePreview(
                originalURL: url,
                originalName: originalName,
                newName: newName,
                newURL: newURL
            ))
        }

        return previews
    }

    private static func resolveCollision(
        name: String,
        existingFiles: Set<String>,
        usedNames: Set<String>,
        originalName: String
    ) -> String {

        // If renaming to itself, no collision
        if name == originalName {
            return name
        }

        // Check if name conflicts with existing files (excluding files we're renaming)
        // or with names we've already planned to use
        if !existingFiles.contains(name) && !usedNames.contains(name) {
            return name
        }

        // Generate collision suffix _A, _B, etc.
        let ext = (name as NSString).pathExtension
        let nameWithoutExt = ext.isEmpty ? name : (name as NSString).deletingPathExtension

        let suffixes = (0..<26).map { String(Character(UnicodeScalar(65 + $0)!)) } // A-Z

        for suffix in suffixes {
            let candidate = ext.isEmpty ? "\(nameWithoutExt)_\(suffix)" : "\(nameWithoutExt)_\(suffix).\(ext)"

            if candidate == originalName {
                return candidate
            }

            if !existingFiles.contains(candidate) && !usedNames.contains(candidate) {
                return candidate
            }
        }

        // Fallback: use UUID
        let uuid = UUID().uuidString.prefix(8)
        return ext.isEmpty ? "\(nameWithoutExt)_\(uuid)" : "\(nameWithoutExt)_\(uuid).\(ext)"
    }

    static func applyRenames(previews: [RenamePreview]) -> RenameResult {
        let fileManager = FileManager.default
        var renamedCount = 0

        // First pass: rename to temporary names to avoid conflicts
        var tempMappings: [(temp: URL, final: URL)] = []

        for preview in previews {
            // Skip if name unchanged
            if preview.originalName == preview.newName {
                renamedCount += 1
                continue
            }

            let tempName = ".__temp_\(UUID().uuidString)_\(preview.newName)"
            let tempURL = preview.originalURL.deletingLastPathComponent().appendingPathComponent(tempName)

            do {
                try fileManager.moveItem(at: preview.originalURL, to: tempURL)
                tempMappings.append((temp: tempURL, final: preview.newURL))
            } catch {
                // Rollback
                for mapping in tempMappings {
                    try? fileManager.moveItem(at: mapping.temp, to: preview.originalURL)
                }
                return RenameResult(success: false, count: 0, error: error.localizedDescription)
            }
        }

        // Second pass: rename from temp to final names
        for mapping in tempMappings {
            do {
                try fileManager.moveItem(at: mapping.temp, to: mapping.final)
                renamedCount += 1
            } catch {
                return RenameResult(success: false, count: renamedCount, error: error.localizedDescription)
            }
        }

        return RenameResult(success: true, count: renamedCount, error: nil)
    }
}
