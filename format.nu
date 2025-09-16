#!/usr/bin/env nu

let start = jj log -r "@" --no-graph --limit 1 -T "change_id.short()" | ansi strip
jj new -A @ -m "chore: format"
let current = jj log -r "@" --no-graph --limit 1 -T "change_id.short()" | ansi strip

(
    verible-verilog-format 
    --indentation_spaces 4 
    --inplace 
    ...(glob **/*.v)
)

jj new -A @
let newest = jj log -r "@" --no-graph --limit 1 -T "change_id.short()" | ansi strip

jj log -r $"($start) | ($current) | ($newest)" | print

print $"Formatted and created new empty commit. If desired, run `jj squash --from ($current) --to ($start)` to put into previous commit."
