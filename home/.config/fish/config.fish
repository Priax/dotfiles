if test -f ~/.local/share/fish/hm-session-vars.fish
    source ~/.local/share/fish/hm-session-vars.fish
end

set -g fish_greeting 'Stay silly !! <3'

if status is-interactive
    if type -q fnm
        fnm env --use-on-cd --shell fish | source
    end

    alias neofetch=fastfetch
    alias yt='mpv --no-video --cache=yes --demuxer-readahead-secs=20'

    if not set -q SSH_AUTH_SOCK
        set -gx SSH_AUTH_SOCK ~/.ssh/agent.sock
        ssh-add -l >/dev/null 2>&1
        if test $status -eq 2
            rm -f $SSH_AUTH_SOCK
            ssh-agent -a $SSH_AUTH_SOCK >/dev/null
        end
    end
end
