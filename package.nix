{
  lib,
  rustPlatform,
  fetchurl,
  pkg-config,
  patchelf,
  wayland,
  libxkbcommon,
  libglvnd,
  rev ? "dirty",
}:

let
  # The wallpaper's depth network, Depth Anything V2 Small (Apache-2.0), at
  # the revision depth/build.rs checks for. Its build script would download
  # it, which the sandbox doesn't allow.
  depthWeights = fetchurl {
    url = "https://huggingface.co/depth-anything/Depth-Anything-V2-Small/resolve/03876f8651c73a60fe4c2c48294e09fcb6838fcf/depth_anything_v2_vits.pth";
    hash = "sha256-cV+t4Tvo8in4pwzAIGb2VvJCOlnv/QV5GXu/V4YOE3g=";
  };
in

rustPlatform.buildRustPackage {
  pname = "snowhush";
  version = "${(lib.importTOML ./linux/Cargo.toml).package.version}-${rev}";

  src = lib.cleanSource ./.;

  # The Linux app. ../core is a path dependency.
  cargoRoot = "linux";
  buildAndTestSubdir = "linux";
  cargoLock.lockFile = ./linux/Cargo.lock;

  env.SNOWHUSH_DEPTH_WEIGHTS = depthWeights;

  nativeBuildInputs = [
    pkg-config
    patchelf
  ];
  buildInputs = [
    wayland
    libxkbcommon
  ];

  # EGL and GLES are loaded at runtime. They go on the binary's RUNPATH, after
  # fixup has shrunk it, rather than into a wrapper script: a shell looks for
  # the app with `pgrep -x snowhush`, which a .snowhush-wrapped would dodge.
  postFixup = ''
    patchelf --add-rpath ${
      lib.makeLibraryPath [
        libglvnd
        wayland
      ]
    } $out/bin/snowhush
  '';

  postInstall = ''
    install -Dm644 linux/packaging/snowhush.desktop $out/share/applications/snowhush.desktop
    install -Dm644 site/assets/icon-512.png $out/share/icons/hicolor/512x512/apps/snowhush.png
    install -Dm644 site/assets/icon-64.png $out/share/icons/hicolor/64x64/apps/snowhush.png
  '';

  # The tests want a display.
  doCheck = false;

  meta = {
    description = "Snow on a Hyprland desktop that settles on windows and on a Quickshell shell's own surfaces";
    homepage = "https://github.com/Vobledoble/Snowhush";
    license = {
      shortName = "polyform-nc";
      fullName = "PolyForm Noncommercial License 1.0.0";
      spdxId = "PolyForm-Noncommercial-1.0.0";
      url = "https://polyformproject.org/licenses/noncommercial/1.0.0";
      free = false;
      redistributable = true;
    };
    platforms = lib.platforms.linux;
    mainProgram = "snowhush";
  };
}
