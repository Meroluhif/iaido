# Sunset Gray: prompt and syntax colours
status is-interactive; or exit
set -g fish_color_normal f3f3f5
set -g fish_color_command 62b6e8 --bold
set -g fish_color_keyword c792de
set -g fish_color_param f3f3f5
set -g fish_color_option ffd08a
set -g fish_color_quote 7fd1a0
set -g fish_color_redirection ff9e64
set -g fish_color_end ff9e64
set -g fish_color_operator 6fd3d9
set -g fish_color_escape c792de
set -g fish_color_error ff5c7a
set -g fish_color_comment 8d919b
set -g fish_color_autosuggestion 8d919b
set -g fish_color_valid_path --underline
set -g fish_color_selection --background=623e4a
set -g fish_color_search_match --background=623e4a
set -g fish_pager_color_prefix ff5c7a --bold
set -g fish_pager_color_completion f3f3f5
set -g fish_pager_color_description b0b3bb
set -g fish_pager_color_selected_background --background=623e4a
starship init fish | source
