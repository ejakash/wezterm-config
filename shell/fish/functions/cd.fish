# Fish's stock cd is itself an autoloaded wrapper around the builtin: it keeps
# the directory history ($dirprev/$dirnext) fed and implements `cd -`. Defining
# our own cd shadows it, so load the stock definition under a private name and
# delegate every real directory change to it — plain `builtin cd` here would
# silently break `cd -`, prevd and nextd.
if test -r "$__fish_data_dir/functions/cd.fish"
    source $__fish_data_dir/functions/cd.fish
    functions --copy cd __smart_cd_stock
else
    function __smart_cd_stock
        builtin cd $argv
    end
end

function cd --description 'smart-cd: cd normally, or fall back to fuzzy picker'
    # Non-interactive shells: pass through to stock cd.
    if not status is-interactive
        __smart_cd_stock $argv
        return
    end

    # Dependencies missing? Pass through to stock cd.
    if not type -q fzf
        __smart_cd_stock $argv
        return
    end
    if not type -q fd; and not type -q fdfind
        __smart_cd_stock $argv
        return
    end

    # No args -> open picker
    if test (count $argv) -eq 0
        __smart_cd_pick
        return
    end

    set -l first $argv[1]

    # If first arg looks like a real path (exists, absolute, relative dotted,
    # or tilde-prefixed) or is dash-led (`cd -`, `cd --`), pass to stock cd
    # unchanged.
    if test -d "$first"; or test -f "$first"; \
        or string match -q -- '-*' $first; \
        or string match -q '.*' -- $first; \
        or string match -q '/*' -- $first; \
        or string match -q '~*' -- $first
        __smart_cd_stock $argv
        return
    end

    # Otherwise treat the args as a fuzzy query
    __smart_cd_pick "$argv"
end
