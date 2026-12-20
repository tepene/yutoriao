# fish completion for yutoriao (/usr/bin/yutoriao). Complete the names of the
# recipes, with their descriptions, for the first argument.

function __yutoriao_recipes
    yutoriao --dump --dump-format json 2>/dev/null \
        | jq -r '.recipes[] | select(.private | not) | "\(.name)\t\(.doc // "")"'
end

complete -c yutoriao -f
complete -c yutoriao -n __fish_use_subcommand -a '(__yutoriao_recipes)'
