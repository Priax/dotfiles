# shellcheck shell=bash

LADYBIRD_SRC="$HOME/src/ladybird"
LADYBIRD_BRANCH=groupes-onglets
LADYBIRD_REMOTE=perso
LADYBIRD_FORK=https://github.com/Priax/ladybird

ladybird_git() { git -C "$LADYBIRD_SRC" "$@"; }

ladybird_pin() {
    python3 -I - "$REPO_DIR/nix/pkgs/ladybird.json" "$@" <<'EOF'
import json, sys

path, *values = sys.argv[1:]
pin = json.load(open(path))
if not values:
    sys.exit(print(pin["version"]))
pin["panneaux"] = dict(zip(("base", "commit", "hash"), values))
with open(path, "w") as file:
    file.write(json.dumps(pin, indent=2) + "\n")
EOF
}

ladybird_diff() {
    local attributes status=0
    attributes="$(mktemp)"
    printf '%s\n' '*.h diff=cpp' '*.cpp diff=cpp' '*.rs diff=rust' '*.py diff=python' '*.css diff=css' >"$attributes"
    ladybird_git -c core.attributesFile="$attributes" diff --no-ext-diff --abbrev=13 "$1" "$2" || status=$?
    rm "$attributes"
    return "$status"
}

ladybird_update_version() {
    local wanted=$1 pinned
    pinned="$(ladybird_pin)"
    [[ $wanted != "$pinned" && $(printf '%s\n' "$wanted" "$pinned" | sort -V | tail -1) == "$wanted" ]] || return 0

    info "Ladybird officiel..."
    python3 -I "$REPO_DIR/lib/update-ladybird.py" "$REPO_DIR/nix/pkgs" || return 1
    pinned="$(ladybird_pin)"
    [[ $wanted == "$pinned" ]] || warn "  ta branche part de $wanted, la version officielle est $pinned"
}

ladybird_progress() {
    local tty=""
    [[ ! -t 2 ]] || tty=1

    awk -v tty="$tty" '
        function clear() { if (tty) printf "\r\033[K" }
        function status(text) {
            if (tty) printf "\r\033[K\033[?7l  %s\033[?7h", text
            fflush()
        }
        function keep(text) {
            if (++kept > 40) return
            clear()
            print "  " (kept == 40 ? "… (suite dans le journal)" : text)
            fflush()
        }
        function start_error() {
            if (failing) return
            failing = 1
            kept = 0
            if (step != "") keep(tty ? "\033[0;31m" step "\033[0m" : step)
        }

        { builder = sub(/^[A-Za-z0-9][A-Za-z0-9._+-]*> /, "") }

        /Skipping impure flag|^ninja: build stopped/ { next }
        !builder && /^ +(>|Reason: |Output paths:|Last [0-9]+ log lines:|nix log |\/nix\/store\/)|For full logs, run/ { next }

        builder && /^\[[0-9]+\/[0-9]+\] / { failing = 0; step = $0; status(step); next }
        builder && sub(/^Running phase: /, "") { failing = 0; step = $0; status(step); next }
        builder && /^(patching file|Hunk .* succeeded|-- )/ { failing = 0; next }

        builder && /^FAILED: / { start_error(); skip_command = 1; next }
        skip_command { skip_command = 0; next }
        !builder && /^error:/ { failing = 1; kept = 0; keep($0); next }
        /FAILED|CMake Error|[Ee]rror: |undefined reference/ { start_error() }
        failing { keep($0); next }

        !builder { status($0) }
        END { clear() }
    ' >&2
}

ladybird_nix_build() {
    local nix=$1 log=$2
    shift 2
    { "$nix" build -L "$@" "$REPO_DIR#ladybird-panneaux" 2>&1 >&3 | tee "$log" | ladybird_progress; } 3>&1
}

ladybird_build() {
    local nix=$1 base=$2 commit=$3 out=$4
    local file hash log
    file="$(mktemp -d)/panneaux.diff"
    log="$(mktemp --suffix=.log)"

    ladybird_diff "$base" "$commit" >"$file" || return 1
    hash="$("$nix" hash file --sri "$file")" || return 1
    "$nix" store add --mode flat --hash-algo sha256 --name panneaux.diff "$file" >/dev/null || return 1
    rm -r "${file%/*}"
    ladybird_pin "$base" "$commit" "$hash" || return 1

    info "Compilation (de 15 à 40 minutes, journal: $log)..."
    if ! ladybird_nix_build "$nix" "$log" --cores "$(($(nproc) > 2 ? $(nproc) - 2 : 1))" -o "$out/paquet"; then
        ! grep -q 'saving rejects' "$log" || warn "  conflit avec la version officielle: voir $LADYBIRD_SRC/tempo.txt"
        return 1
    fi
    rm "$log"
}

ladybird_publish() {
    local nix=$1 base=$2 commit=$3
    local hash
    ladybird_git push --force-with-lease "$LADYBIRD_REMOTE" "$LADYBIRD_BRANCH" || return 1

    hash="$("$nix" store prefetch-file --json --name panneaux.diff "$LADYBIRD_FORK/compare/$base...$commit.diff" |
        python3 -I -c 'import json, sys; print(json.load(sys.stdin)["hash"])')" || return 1
    if ! grep -qF "$hash" "$REPO_DIR/nix/pkgs/ladybird.json"; then
        warn "  le diff de GitHub diffère du diff local: le prochain switch recompilera"
        ladybird_pin "$base" "$commit" "$hash"
    fi
}

ladybird_restore() {
    cp "$LADYBIRD_OLD"/ladybird* "$REPO_DIR/nix/pkgs/"
    rm -r "$LADYBIRD_OLD"
    info "Les dotfiles gardent la version précédente de Ladybird"
}

cmd_ladybird() {
    [[ $OS == linux ]] || die "dot ladybird ne marche que sous Linux"

    local nix version base commit
    nix="$(nix_bin)" || die "nix est introuvable"
    [[ $(ladybird_git branch --show-current) == "$LADYBIRD_BRANCH" ]] ||
        die "$LADYBIRD_SRC n'est pas sur la branche $LADYBIRD_BRANCH"
    ladybird_git diff --quiet HEAD || die "commite d'abord tes changements dans $LADYBIRD_SRC"
    commit="$(ladybird_git rev-parse HEAD)"
    version="$(ladybird_git describe --tags --abbrev=0)" || die "aucune version officielle sous $LADYBIRD_BRANCH"
    base="$(ladybird_git rev-parse "$version^{commit}")"

    local out="$LADYBIRD_SRC/Build"
    mkdir -p "$out"
    LADYBIRD_OLD="$(mktemp -d)"
    cp "$REPO_DIR"/nix/pkgs/ladybird{.json,-cargo.lock} "$LADYBIRD_OLD"
    trap ladybird_restore EXIT

    if ladybird_update_version "$version" &&
        ladybird_build "$nix" "$base" "$commit" "$out" &&
        info "Tests..." &&
        "$nix" run "$REPO_DIR#ladybird-essais" -- "$out/paquet/bin/ladybird" &&
        info "Fichiers de clangd..." &&
        "$nix" build -o "$out/interface" "$REPO_DIR#ladybird-panneaux.interface.clangd" &&
        python3 -I "$REPO_DIR/lib/ladybird-clangd.py" "$out/interface-clangd" "$LADYBIRD_SRC"; then
        ok "Tout passe pour ${commit:0:11}"
        if ask "Pousser sur $LADYBIRD_REMOTE/$LADYBIRD_BRANCH et garder cette version dans les dotfiles ?" &&
            ladybird_publish "$nix" "$base" "$commit"; then
            trap - EXIT
            rm -r "$LADYBIRD_OLD"
            info "Pour appliquer les changements sudo nixos-rebuild switch --flake $REPO_DIR#$(hostname -s)"
            return 0
        fi
    else
        fail "Ladybird: ${commit:0:11} n'a pas fonctionné, rien n'est poussé"
    fi
}
