#!/usr/bin/env zsh

lfcd() {
    cd "$(command lf -print-last-dir "$@")" || return
}

f() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"

    if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        cd -- "$cwd" || return
    fi

    command rm -f -- "$tmp"
}

onefetch() {
    local palette_flag=--no-color-blocks
    # Versions before 3.4.0 use the old flag name
    [[ "$(command onefetch --help)" == *--no-color-palette* ]] && palette_flag=--no-color-palette

    command onefetch "$palette_flag" --no-merges --include-hidden "$@"
}
