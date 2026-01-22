# Drop Zone Renamer

A minimal macOS menubar app for batch renaming files via drag-and-drop.

## Requirements

- macOS 13.0+
- Apple Silicon Mac (arm64)
- Xcode 15.0+

## Build & Run

### Option 1: Xcode

1. Open `Drop Zone Renamer.xcodeproj` in Xcode
2. Select "My Mac" as the run destination
3. Press Cmd+R to build and run

### Option 2: Command Line

```bash
cd "Drop Zone Renamer"

# Build
xcodebuild -project "Drop Zone Renamer.xcodeproj" \
           -scheme "Drop Zone Renamer" \
           -configuration Release \
           -arch arm64 \
           build

# Run (after build)
open ~/Library/Developer/Xcode/DerivedData/Drop_Zone_Renamer-*/Build/Products/Release/Drop\ Zone\ Renamer.app
```

Or build directly to a specific location:

```bash
xcodebuild -project "Drop Zone Renamer.xcodeproj" \
           -scheme "Drop Zone Renamer" \
           -configuration Release \
           -arch arm64 \
           CONFIGURATION_BUILD_DIR=./build \
           build

# Run
open ./build/Drop\ Zone\ Renamer.app
```

## Usage

1. Click the menubar icon (circular arrows) to open the drop zone
2. Drag files into the drop area
3. Configure renaming options:
   - **Prefix**: Text prepended to each filename (default: "IMG_")
   - **Counter**: Number format (001, 0001, or 1)
   - **Keep original name**: Appends counter to original filename
4. Click **Preview** to see proposed names without changing files
5. Click **Apply** to rename files

## Features

- Drag-and-drop file selection
- Configurable prefix and counter styles
- Preview before applying changes
- Preserves file extensions
- Handles filename collisions with _A, _B, etc. suffixes
- Runs as a menubar app (no dock icon)

## Project Structure

```
Drop Zone Renamer/
├── Drop Zone Renamer.xcodeproj/
│   └── project.pbxproj
├── Drop Zone Renamer/
│   ├── DropZoneRenamerApp.swift   # App entry point & menubar setup
│   ├── ContentView.swift          # Main UI with drag-drop zone
│   └── FileRenamer.swift          # Rename logic & collision handling
└── README.md
```
