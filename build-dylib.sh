#!/bin/bash
# Build libRSDKv3.dylib — same engine sources as the standalone .app, but
# without main.cpp and with Library.cpp's C entry points. The launcher
# dlopens this and calls RetroEngine_Run(dataDir) to embed Sonic CD.
set -euo pipefail
cd "$(dirname "$0")"

OUT_DIR="build/dylib"
OUT="${OUT_DIR}/libRSDKv3.dylib"
mkdir -p "${OUT_DIR}"

DEFINES=(
    "-DRSDK_REVISION=3"
)

INCLUDES=(
    "-Idependencies/all/tinyxml2"
    "-Idependencies/all/theoraplay"
    "-IRSDKv3"
    "-Idependencies/mac/SDL2.framework/Headers"
    "-Idependencies/mac"
    "-isystem" "/opt/homebrew/include"
    # System Vorbis/Ogg/Theora headers via /Library/Frameworks (where the
    # standalone .app picks them up too)
    "-F/Library/Frameworks"
)

FRAMEWORKS=(
    "-Fdependencies/mac"
    "-F/Library/Frameworks"
    "-framework" "SDL2"
    "-framework" "Vorbis"
    "-framework" "Ogg"
    "-framework" "Theora"
    "-framework" "OpenGL"
    "-framework" "Cocoa"
    "-framework" "AppKit"
    "-framework" "Foundation"
)

# All RSDKv3 sources except main.cpp (the dylib has no entry point).
SRCS_CPP=()
for f in RSDKv3/*.cpp; do
    case "$(basename "$f")" in
        main.cpp) ;;
        *) SRCS_CPP+=("$f") ;;
    esac
done
SRCS_CPP+=("dependencies/all/tinyxml2/tinyxml2.cpp")

SRCS_C=(RSDKv3/fcaseopen.c dependencies/all/theoraplay/theoraplay.c)
SRCS_MM=(dependencies/mac/cocoaHelpers.mm)

CXXFLAGS=(-std=gnu++17 -O2 -fPIC -Wno-deprecated-declarations -Wno-non-c-typedef-for-linkage)
CFLAGS=(-std=gnu11 -O2 -fPIC -Wno-deprecated-declarations)
MMFLAGS=(-fobjc-arc -O2 -fPIC)

echo "==> compiling $((${#SRCS_CPP[@]} + ${#SRCS_C[@]} + ${#SRCS_MM[@]})) sources"

OBJS=()
for src in "${SRCS_CPP[@]}"; do
    obj="${OUT_DIR}/$(basename "${src%.*}").o"
    OBJS+=("$obj")
    clang++ "${CXXFLAGS[@]}" "${DEFINES[@]}" "${INCLUDES[@]}" \
        -target arm64-apple-macos10.15 \
        -c "$src" -o "$obj"
done
for src in "${SRCS_C[@]}"; do
    obj="${OUT_DIR}/$(basename "${src%.*}").o"
    OBJS+=("$obj")
    clang "${CFLAGS[@]}" "${DEFINES[@]}" "${INCLUDES[@]}" \
        -target arm64-apple-macos10.15 \
        -c "$src" -o "$obj"
done
for src in "${SRCS_MM[@]}"; do
    obj="${OUT_DIR}/$(basename "${src%.*}").o"
    OBJS+=("$obj")
    clang "${MMFLAGS[@]}" "${DEFINES[@]}" "${INCLUDES[@]}" \
        -target arm64-apple-macos10.15 \
        -c "$src" -o "$obj"
done

echo "==> linking ${OUT}"
# Add LC_RPATHs so the dynamic loader finds SDL2/Vorbis/Ogg/Theora at
# runtime when the dylib is loaded from inside another .app bundle.
# Convention: dylib lives at <Bundle>/Contents/Resources/Engines/, frameworks
# at <Bundle>/Contents/Frameworks/ (= ../../Frameworks from dylib).
clang++ -dynamiclib -target arm64-apple-macos10.15 \
    -install_name "@rpath/libRSDKv3.dylib" \
    -Wl,-rpath,@loader_path/../../Frameworks \
    -Wl,-rpath,@loader_path \
    -o "${OUT}" \
    "${OBJS[@]}" \
    "${FRAMEWORKS[@]}"

ls -la "${OUT}"
nm -gU "${OUT}" 2>/dev/null | grep -E "RetroEngine_(Run|SetResourcesPath)" || true
echo "Built: ${OUT}"
