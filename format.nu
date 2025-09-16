#!/usr/bin/env nu

# Get op log, in case of disaster
let op_log_start = jj op log --no-graph --limit 1 -T "id.short()"

print $"Operation Log start: ($op_log_start)"

# Create new commit for formatting
let start = jj log -r "@" --no-graph --limit 1 -T "change_id.short()" | ansi strip
let is_start_empty = jj log -r "@ & empty()" -T "change_id.short()" --no-graph | ansi strip | is-not-empty

let current = if ($is_start_empty) {
    jj describe -m "chore: format"
    $start
} else {
    jj new -A @ -m "chore: format"
    jj log -r "@" --no-graph --limit 1 -T "change_id.short()" | ansi strip
}

# Format
try {
    (
        verible-verilog-format 
        --indentation_spaces 4 
        --inplace 
        ...(glob **/*.v)
    )
} catch {|e|
    jj op restore ($op_log_start | ansi strip)
    error make $e
}

let is_current_empty = jj log -r "@ & empty()" -T "change_id.short()" --no-graph | ansi strip | is-not-empty

if ($is_current_empty) {
    print "No formatting changes, discarding changes"
    jj op restore ($op_log_start | ansi strip)
    return
}

jj new -A @
let newest = jj log -r "@" --no-graph --limit 1 -T "change_id.short()" | ansi strip

jj log -r $"($start) | ($current) | ($newest)" | print

print $"Formatted and created new empty commit."

if (not $is_start_empty) {
    print "Do you want to squash right now?"
    let ans = input "y/N: "
    if ($ans | str downcase | str starts-with "y") {
        jj squash --from $current --to $start
        jj abandon $start
        jj abandon $newest
        jj edit $start
    }
}
