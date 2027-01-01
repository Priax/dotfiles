{
  config,
  dotfiles,
  pkgs,
  ...
}:

{
  home.sessionPath = [ "$HOME/.local/share/fnm/aliases/default/bin" ];

  programs = {
    man.generateCaches = true;

    newsboat = {
      enable = true;
      autoReload = true;
    };
  };

  xdg.configFile."newsboat/urls".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/newsboat/urls";

  home.packages = with pkgs; [
    gcc
    gnumake
    gdb
    cmake
    pkg-config
    git
    rsync
    curl
    wget
    unzip
    zip
    file
    jq
    man-pages

    go
    tree-sitter
    imagemagick
    ffmpeg

    alsa-utils
    autoconf-archive
    awscli2
    bc
    bpftools
    byacc
    ccache
    (runCommand "clang-seul" { } ''
      mkdir -p $out/bin
      ln -s ${clang}/bin/clang ${clang}/bin/clang++ $out/bin/
    '')
    clang-tools
    coccinelle
    compsize
    cppcheck
    cscope
    dnsutils
    dos2unix
    doxygen
    dpkg
    dtc
    efibootmgr
    fastfetch
    gh
    git-filter-repo
    gitleaks
    gnupg
    gperf
    heaptrack
    indent
    libcaca
    libtool
    llvm
    ltrace
    minicom
    mtr
    nasm
    neovim
    nmap
    nvd
    opensc
    patchelf
    perf
    picocom
    qemu
    rubberband
    (runCommand "smatch-seul" { } ''
      mkdir -p $out/bin
      ln -s ${smatch}/bin/smatch $out/bin/
    '')
    strace
    tcpdump
    texinfo
    traceroute
    tree
    uv
    valgrind
    whois
    wineWow64Packages.staging
    winetricks
    yt-dlp

    rustup
    cargo-audit
    cargo-binutils
    (runCommand "cargo-clean-recursive-seul" { } ''
      install -D ${cargo-clean-recursive}/bin/.cargo-clean-recursive-wrapped $out/bin/cargo-clean-recursive
    '')
    cargo-edit
    cargo-flamegraph
    cargo-generate
    cargo-make
    cargo-public-api
    cargo-tauri
    trunk
    twiggy
    wasm-pack
    fnm
    npm-check-updates
    ngrok
    deno

    (python3.withPackages (
      ps: with ps; [
        notebook
        openpyxl
        scrapy
      ]
    ))
    (texliveMedium.withPackages (
      ps: with ps; [
        collection-bibtexextra
        collection-formatsextra
        collection-humanities
        collection-langchinese
        collection-latexextra
        collection-music
        collection-pstricks
        collection-publishers
      ]
    ))

    oldstandard
  ];
}
