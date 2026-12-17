{
  description = "Universal File Converter";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: {
        default =
          let
            # unmodified upstream wasm, so it's fetched instead of committed
            occt = pkgs.fetchurl {
              url = "https://registry.npmjs.org/occt-import-js/-/occt-import-js-0.0.23.tgz";
              hash = "sha512-RFfYQXYFX5C1mB1Aywm0ShcUKzXOr/VzTnlzhBSDJOR6YCAPt1HYCzeXWg1vwwjn/cUxwqRNhhtf1dlewoZYCQ==";
            };
          in
          pkgs.runCommand "file-converter-site" { } ''
            cp -r ${./site} $out
            chmod -R u+w $out
            tar -xzf ${occt} -C "$TMPDIR" package/dist/occt-import-js.wasm
            mkdir -p $out/a/cad
            cp "$TMPDIR/package/dist/occt-import-js.wasm" $out/a/cad/occt-import-js.6b3fb98a03.wasm

            # the two custom engine builds must be dropped into site/ by hand (see README)
            for f in a/ffmpeg/ffmpeg.07c601d346.wasm a/magick/magick.729ea8a490.wasm; do
              [ -f "$out/$f" ] || { echo "missing site/$f" >&2; exit 1; }
            done
          '';
      });

      # quick local preview: nix run . -> http://localhost:8080
      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = toString (
            pkgs.writeShellScript "serve-file-converter" ''
              exec ${pkgs.caddy}/bin/caddy file-server --listen :8080 --root ${self.packages.${pkgs.stdenv.hostPlatform.system}.default}
            ''
          );
        };
      });
    };
}
