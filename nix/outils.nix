{ pkgs, ... }:

{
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

    # Dépendances de la config nvim (voir install_nvim_deps de dot)
    go
    tree-sitter
    imagemagick
    ffmpeg
    wl-clipboard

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
    iptstate
    libcaca
    libtool
    llvm
    ltrace
    mariadb
    minicom
    mtr
    nasm
    neovim
    nginx
    nmap
    opensc
    paps
    patchelf
    picocom
    pinfo
    qemu
    rubberband
    (runCommand "smatch-seul" { } ''
      mkdir -p $out/bin
      ln -s ${smatch}/bin/smatch $out/bin/
    '')
    sparse
    strace
    tcpdump
    texinfo
    timidity
    traceroute
    tree
    uv
    valgrind
    valkey
    whois
    wineWow64Packages.staging
    winetricks

    rustup
    cargo-audit
    cargo-binutils
    cargo-clean-recursive
    cargo-edit
    cargo-flamegraph
    cargo-generate
    cargo-make
    cargo-public-api
    cargo-tauri
    cargo-watch
    microserver
    sqlx-cli
    trunk
    twiggy
    wasm-pack
    ghc
    cabal-install
    stack
    haskell-language-server
    nodejs_24
    nest-cli
    npm-check-updates
    pm2
    wrangler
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
        collection-games
        collection-humanities
        collection-langarabic
        collection-langchinese
        collection-langcyrillic
        collection-langgreek
        collection-langjapanese
        collection-langkorean
        collection-langother
        collection-latexextra
        collection-music
        collection-pstricks
        collection-publishers
      ]
    ))

    comfortaa
    oldstandard
  ];
}
