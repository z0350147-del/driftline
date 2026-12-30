# fish у Driftline: запрошення, колір команд під тему, вітання. Прибирається в налаштуваннях, сторінка «Анімації»
status is-interactive; or return
set -g __drift (path dirname (path resolve (status filename)))

if type -q starship; and not functions -q starship_transient_prompt_func
    # свій starship.toml важливіший за наш
    set -q STARSHIP_CONFIG; or test -e ~/.config/starship.toml; or set -gx STARSHIP_CONFIG $__drift/starship.toml
    # виконана команда лишає по собі тільки ❯: історія коротша, очам легше
    function starship_transient_prompt_func
        starship module character --status=$STARSHIP_CMD_STATUS
    end
    starship init fish | source
    enable_transience
end

# команди пишуться кольором теми. Тема змінилась: колір підхопиться з наступним рядком
function __drift_tint --on-event fish_prompt
    set -l f ~/.config/kitty/driftline.conf
    test -r $f; or return
    set -l c (string match -rg '^cursor #([0-9a-fA-F]{6})$' <$f)
    test -n "$c"; and test "$c" != "$__drift_color"; or return
    set -g __drift_color $c
    set -g fish_color_command $c
    set -g fish_color_search_match --background=$c --foreground=black
    set -g fish_pager_color_prefix $c --bold
    set -g fish_pager_color_selected_background --background=$c
    set -g fish_pager_color_selected_prefix black --bold
    set -g fish_pager_color_selected_completion black
    set -g fish_pager_color_selected_description black
end

# вітання спливає рядок за рядком. Лише в kitty і лише коли його ще не показує сам config.fish
function fish_greeting
    test "$TERM" = xterm-kitty; and test $COLUMNS -ge 60; and type -q fastfetch; or return
    test -r ~/.config/fish/config.fish; and string match -q '*fastfetch*' <~/.config/fish/config.fish; and return
    set -l conf $__drift/fastfetch.jsonc
    test -e ~/.config/fastfetch/config.jsonc; and set conf ~/.config/fastfetch/config.jsonc
    fastfetch --pipe false -c $conf | while read -l line
        echo $line
        sleep 0.008
    end
end
