#!/usr/bin/env bash
# Claude Code status line: shows cwd, model, context usage, effort, and rate limits
# Uses ANSI colors; note that Claude Code renders these with dimmed intensity.

input=$(cat)

# Cache the latest status JSON so in-session tooling (e.g. an autonomous grind
# fleet self-throttling on usage) can read a COMPLETE, normalized rate-limit view.
# Claude Code only sends used_percentage + resets_at per window, so ENRICH the
# cached copy with derived fields: remaining_percentage (100 - used),
# seconds_to_reset, and _cached_at (write epoch, for staleness checks). The status
# line rendered below still reads the raw $input, so the display is unchanged.
# The cache is published atomically (write temp file, then mv) so concurrent
# readers never see partial JSON. When jq deems the payload malformed the
# previous good cache is kept (consumers can detect staleness via _cached_at);
# without jq no validation is possible, and a current raw cache beats none.
_cache="$HOME/.claude/statusline-last.json"
_cache_tmp="$_cache.tmp.$$"
if command -v jq >/dev/null 2>&1; then
    # Validate + enrich in one pass. Slurping (-s) folds the input stream into
    # an array, so requiring exactly one object rejects multi-document streams
    # as well as scalars/arrays; jq -e fails on empty output. Together with
    # [ -s ], only a single nonempty enriched object is ever published; any
    # other payload (malformed, empty, non-object) keeps the previous cache.
    if printf '%s' "$input" | jq -e -s --argjson now "$(date +%s)" '
          if length == 1 and (.[0] | type) == "object" then
            .[0]
            | ._cached_at = $now
            | (if .rate_limits.five_hour.used_percentage != null then .rate_limits.five_hour.remaining_percentage = (100 - .rate_limits.five_hour.used_percentage) else . end)
            | (if .rate_limits.seven_day.used_percentage != null then .rate_limits.seven_day.remaining_percentage = (100 - .rate_limits.seven_day.used_percentage) else . end)
            | (if .rate_limits.five_hour.resets_at != null then .rate_limits.five_hour.seconds_to_reset = (.rate_limits.five_hour.resets_at - $now) else . end)
            | (if .rate_limits.seven_day.resets_at != null then .rate_limits.seven_day.seconds_to_reset = (.rate_limits.seven_day.resets_at - $now) else . end)
          else empty end
        ' > "$_cache_tmp" 2>/dev/null && [ -s "$_cache_tmp" ]; then
        mv "$_cache_tmp" "$_cache" 2>/dev/null || rm -f "$_cache_tmp"
    else
        # keep the last good cache, but say so — a silently dead cache
        # pipeline would look identical to a healthy one
        rm -f "$_cache_tmp"
        echo "statusline: payload rejected (not a single JSON object); cache not updated" >&2
    fi
else
    printf '%s' "$input" > "$_cache_tmp"
    mv "$_cache_tmp" "$_cache" 2>/dev/null || rm -f "$_cache_tmp"
fi

# Rendering below needs jq; without it, say so instead of erroring seven times.
if ! command -v jq >/dev/null 2>&1; then
    printf 'statusline: jq not installed\n'
    exit 0
fi

# Parse all scalar fields in one jq pass (this script runs on every refresh).
# One value per line; none of these fields can meaningfully contain a newline.
{
    read -r session_id
    read -r cwd
    read -r model
    read -r used_pct
    read -r effort
    read -r five_hour_pct
    read -r five_hour_reset
} < <(printf '%s' "$input" | jq -r '
    (.session_id // ""),
    (.cwd // ""),
    (.model.display_name // ""),
    (.context_window.used_percentage // ""),
    (.effort.level // ""),
    (.rate_limits.five_hour.used_percentage // ""),
    (.rate_limits.five_hour.resets_at // "")' 2>/dev/null)
raw_cwd="$cwd"

# Shorten cwd: $GH takes priority over $REPO, which takes priority over ~
if [ -n "$cwd" ]; then
    if [ -n "${GH:-}" ] && [[ "$cwd" == "$GH"* ]]; then
        cwd="\$GH${cwd#"$GH"}"
    elif [ -n "${REPO:-}" ] && [[ "$cwd" == "$REPO"* ]]; then
        cwd="\$REPO${cwd#"$REPO"}"
    elif [[ "$cwd" == "$HOME"* ]]; then
        cwd="~${cwd#"$HOME"}"
    fi
fi

# ANSI color codes
RESET=$'\033[0m'
BOLD=$'\033[1m'
DIM=$'\033[2m'

# Section colors
COLOR_CWD=$'\033[38;5;75m'       # steel blue   — directory
COLOR_MODEL=$'\033[38;5;141m'    # soft purple  — model name
COLOR_CTX_OK=$'\033[38;5;114m'   # soft green   — context (healthy)
COLOR_CTX_WARN=$'\033[38;5;214m' # amber        — context (>70% used)
COLOR_CTX_CRIT=$'\033[38;5;203m' # soft red     — context (>90% used)
COLOR_EFFORT=$'\033[38;5;180m'   # warm tan     — effort level
COLOR_LIMIT_OK=$'\033[38;5;114m' # soft green   — rate limit (low usage)
COLOR_LIMIT_WARN=$'\033[38;5;214m' # amber      — rate limit (>60% used)
COLOR_LIMIT_CRIT=$'\033[38;5;203m' # soft red   — rate limit (>85% used)
COLOR_DIM=$'\033[38;5;244m'      # grey         — secondary info
COLOR_BRANCH=$'\033[38;5;183m'   # soft lavender — git branch
COLOR_WORKTREE=$'\033[38;5;208m' # orange       — linked worktree marker
COLOR_SEP=$'\033[38;5;238m'      # dark grey    — separator

SEP="${COLOR_SEP} | ${RESET}"

# Build output parts as an array of already-colored strings
parts=()

# Session id tail (last 4 chars) to match a terminal against the dashboard.
if [ -n "$session_id" ]; then
    parts+=("$(printf "${COLOR_DIM}#%s${RESET}" "${session_id: -4}")")
fi

if [ -n "$cwd" ]; then
    parts+=("$(printf "${COLOR_CWD}${BOLD}%s${RESET}" "$cwd")")
fi

# Git branch (if cwd is inside a git repo)
if [ -n "$cwd" ]; then
    branch=$(git -C "$raw_cwd" symbolic-ref --short HEAD 2>/dev/null)
    if [ -n "$branch" ]; then
        branch_str="$(printf "${COLOR_BRANCH}${DIM}⎇ %s${RESET}" "$branch")"

        # Linked worktree detection: in the main checkout, --git-dir and
        # --git-common-dir are the same path; in a linked worktree they differ
        # (git-dir points into <main-repo>/.git/worktrees/<name>).
        # --path-format=absolute (git >= 2.31) is required: without it the two
        # come back in different forms from a subdirectory (absolute vs
        # relative) and every subdir session shows a bogus worktree badge.
        # On older git both calls fail -> both empty -> no badge, never a false one.
        gitdir=$(git -C "$raw_cwd" rev-parse --path-format=absolute --git-dir 2>/dev/null)
        commondir=$(git -C "$raw_cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
        if [ -n "$gitdir" ] && [ -n "$commondir" ] && [ "$gitdir" != "$commondir" ]; then
            wt_name=$(basename "$(git -C "$raw_cwd" rev-parse --show-toplevel 2>/dev/null)")
            if [ -n "$wt_name" ]; then
                branch_str="${branch_str}$(printf " ${COLOR_WORKTREE}${DIM}⧉ %s${RESET}" "$wt_name")"
            fi
        fi

        parts+=("$branch_str")
    fi
fi

if [ -n "$model" ]; then
    parts+=("$(printf "${COLOR_MODEL}%s${RESET}" "$model")")
fi

if [ -n "$used_pct" ]; then
    used_int=$(printf "%.0f" "$used_pct")

    if [ "$used_int" -ge 90 ]; then
        CTX_COLOR="$COLOR_CTX_CRIT"
    elif [ "$used_int" -ge 70 ]; then
        CTX_COLOR="$COLOR_CTX_WARN"
    else
        CTX_COLOR="$COLOR_CTX_OK"
    fi

    parts+=("$(printf "${CTX_COLOR}ctx: %d%%${RESET}" "$used_int")")
fi

if [ -n "$effort" ]; then
    parts+=("$(printf "${COLOR_EFFORT}effort: %s${RESET}" "$effort")")
fi

if [ -n "$five_hour_pct" ]; then
    five_hour_int=$(printf "%.0f" "$five_hour_pct")
    if [ "$five_hour_int" -ge 85 ]; then
        LIMIT_COLOR="$COLOR_LIMIT_CRIT"
    elif [ "$five_hour_int" -ge 60 ]; then
        LIMIT_COLOR="$COLOR_LIMIT_WARN"
    else
        LIMIT_COLOR="$COLOR_LIMIT_OK"
    fi

    rate_str="$(printf "${LIMIT_COLOR}5h: %d%%${RESET}" "$five_hour_int")"

    # Append reset time (EST) when usage >= 70%
    five_hour_reset="${five_hour_reset%.*}"   # BSD date -r rejects fractional epochs
    if [ "$five_hour_int" -ge 70 ] && [ -n "$five_hour_reset" ]; then
        if [[ "$(uname)" == "Darwin" ]]; then
            reset_time=$(TZ="America/New_York" date -r "$five_hour_reset" +"%H:%M")
        else
            reset_time=$(TZ="America/New_York" date -d "@$five_hour_reset" +"%H:%M")
        fi
        rate_str="${rate_str}$(printf " ${COLOR_DIM}${DIM}(%s)${RESET}" "$reset_time")"
    fi

    parts+=("$rate_str")
fi

# Join parts with colored separator
result=""
for part in "${parts[@]}"; do
    if [ -z "$result" ]; then
        result="$part"
    else
        result="${result}${SEP}${part}"
    fi
done

# %s, not %b: the color variables hold real escape bytes (ANSI-C quoting),
# so nothing needs interpreting — %b would mangle a cwd/branch containing \t
# and truncate the whole line on \c
printf "%s\n" "$result"
