# Variables et PATH communs à tous les shells, définis dans nix/shell.nix
if test -f ~/.local/share/fish/hm-session-vars.fish
    source ~/.local/share/fish/hm-session-vars.fish
end

# ici plutôt que dans fish_variables, qui n'est pas suivi
set -g fish_greeting 'Stay silly !! <3'

if status is-interactive
    # fnm: change de version de Node selon le .nvmrc du dossier (--use-on-cd)
    if type -q fnm
        fnm env --use-on-cd --shell fish | source
    end

    alias neofetch=fastfetch
    alias yt='mpv --no-video --cache=yes --demuxer-readahead-secs=20'

    # macOS (launchd) et les bureaux Linux fournissent déjà un agent. Sinon (tty, ssh): un seul
    # agent partagé par tous les shells, sur un socket fixe, au lieu d'un nouveau par shell.
    # Les clés y sont ajoutées à leur première utilisation (AddKeysToAgent, nix/ssh.nix).
    if not set -q SSH_AUTH_SOCK
        set -gx SSH_AUTH_SOCK ~/.ssh/agent.sock
        ssh-add -l >/dev/null 2>&1
        # 2: aucun agent derrière le socket
        if test $status -eq 2
            rm -f $SSH_AUTH_SOCK
            ssh-agent -a $SSH_AUTH_SOCK >/dev/null
        end
    end
end
