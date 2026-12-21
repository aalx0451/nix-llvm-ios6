{
  lib,
  runCommand,
  writeText,
  dpkg,
  spec,
  llvmBundle,
  debianConfig ? import ./debian.nix { inherit spec; },
}:

let
  inherit (debianConfig) control;

  preferredOrder = [
    "Package"
    "Name"
    "Version"
    "Architecture"
    "Section"
    "Priority"
    "Essential"
    "Pre-Depends"
    "Depends"
    "Recommends"
    "Suggests"
    "Conflicts"
    "Replaces"
    "Provides"
    "Maintainer"
    "Homepage"
  ];

  isPresent =
    value:
    value != null
    && !(builtins.isList value && value == [ ])
    && !(builtins.isString value && value == "");

  formatFieldValue =
    value:
    if builtins.isList value then
      lib.concatStringsSep ", " (map toString value)
    else
      let
        rawLines = lib.splitString "\n" (lib.removeSuffix "\n" (toString value));
        first = builtins.head rawLines;
        rest = map (line: if line == "" then " ." else " ${line}") (builtins.tail rawLines);
      in
      lib.concatStringsSep "\n" ([ first ] ++ rest);

  renderControl =
    attrs:
    let
      enabled = lib.filterAttrs (_: isPresent) attrs;
      extraKeys = builtins.filter (k: !(builtins.elem k preferredOrder) && k != "Description") (
        builtins.attrNames enabled
      );
      orderedKeys =
        builtins.filter (k: builtins.hasAttr k enabled) preferredOrder
        ++ extraKeys
        ++ lib.optional (builtins.hasAttr "Description" enabled) "Description";
      lines = map (name: "${name}: ${formatFieldValue enabled.${name}}") orderedKeys;
    in
    lib.concatStringsSep "\n" lines + "\n";

  controlFile = writeText "${control.Package}-control" (renderControl control);
  debFileName = "${control.Package}_${control.Version}_${control.Architecture}.deb";
in
runCommand "ios6-llvm-${spec.llvmMajor}-deb"
  {
    nativeBuildInputs = [ dpkg ];
    passthru = {
      inherit debFileName controlFile;
      inherit (debianConfig) control;
    };
    meta = {
      description = "Debian package for LLVM ${spec.llvmVersion} toolchain on iOS 6.1 (armv7)";
      platforms = lib.platforms.linux;
    };
  }
  ''
    mkdir -p pkg "$out"
    cp -a --reflink=auto "${llvmBundle}/." pkg/
    chmod -R u+w pkg

    mkdir -p pkg/DEBIAN
    chmod 0755 pkg pkg/DEBIAN
    install -m 0644 "${controlFile}" pkg/DEBIAN/control

    # Use format 2.0 with gzip for compatibility with iOS 6 dpkg/Cydia
    dpkg-deb --root-owner-group --deb-format=2.0 --uniform-compression -Zgzip --build pkg "$out/${debFileName}"
  ''
