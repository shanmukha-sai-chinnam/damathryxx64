{pkgs}: {
  clamav-sentinel = pkgs.stdenv.mkDerivation {
    pname = "clamav-sentinel";
    version = "1.0.0";
    src = ./clamav-scanner;

    nativeBuildInputs = [pkgs.makeWrapper];
    buildInputs = [pkgs.python3];

    installPhase = ''
      mkdir -p $out/bin $out/share/clamav-scanner
      cp -r src $out/share/clamav-scanner/
      cp -r tests $out/share/clamav-scanner/
      cp docker-compose.yml $out/share/clamav-scanner/
      cp bin/clamav-sentinel $out/bin/clamav-sentinel
      chmod +x $out/bin/clamav-sentinel $out/share/clamav-scanner/src/sentinel.py

      wrapProgram $out/bin/clamav-sentinel \
        --prefix PATH : ${pkgs.lib.makeBinPath [
        pkgs.python3
        pkgs.docker
        pkgs.docker-compose
        pkgs.inotify-tools
        pkgs.libnotify
        pkgs.coreutils
        pkgs.curl
        pkgs.netcat
      ]} \
        --set CLAMAV_SCANNER_DIR "$out/share/clamav-scanner" \
        --set PYTHON "${pkgs.python3}/bin/python3"
    '';

    meta = with pkgs.lib; {
      description = "Real-time inotify file creation scanner with ClamAV daemon";
      license = licenses.mit;
      platforms = platforms.linux;
    };
  };
}
