#!/usr/bin/env bash
# Show Synthetic API quota in tmux status bar.
# Usage: add #(~/.local/bin/tmux-synthetic-quota) to status-right in tmux.conf
# Requires SYNTHETIC_API_KEY env var or ~/.config/synthetic/api_key file.

CACHE_FILE="${TMPDIR:-/tmp}/synthetic-quota.cache"
CACHE_TTL=300  # seconds; /quotas calls don't count against quota

# --- helpers ---

_stat_mtime() {
    stat -f %m "$1" 2>/dev/null || stat -c %Y "$1" 2>/dev/null
}

_cache_usable() {
    [[ -f "$CACHE_FILE" ]] || return 1
    case "$(< "$CACHE_FILE")" in
        *'⚡ err'*|*'⚡ --'*|*'⚡ auth'*|*'⚡ rate'*) return 1 ;;
    esac
    return 0
}

_cached() {
    _cache_usable || return 1
    local age=$(( $(date +%s) - $(_stat_mtime "$CACHE_FILE") ))
    [[ $age -lt $CACHE_TTL ]]
}

_output() {
    printf '%s' "$1"
    printf '%s\n' "$1" > "$CACHE_FILE"
}

# Print a status without caching it, so transient failures don't stick.
_notice() {
    printf '%s' "$1"
}

# On failure keep showing the last good value rather than clearing the bar.
_stale_or_dash() {
    if _cache_usable; then
        cat "$CACHE_FILE"
    else
        _notice '#[fg=colour8]⚡ --'
    fi
    exit 0
}

# colour2=green  colour3=yellow  colour1=red
_pct_color() {
    local pct=$1
    if   [[ $pct -ge 60 ]]; then echo "colour2"
    elif [[ $pct -ge 25 ]]; then echo "colour3"
    else                         echo "colour1"
    fi
}

# --- load API key ---

API_KEY="${SYNTHETIC_API_KEY}"
if [[ -z "$API_KEY" && -f "$HOME/.config/synthetic/api_key" ]]; then
    API_KEY=$(< "$HOME/.config/synthetic/api_key")
fi

if [[ -z "$API_KEY" ]]; then
    _notice '#[fg=colour8]⚡ no key'
    exit 1
fi

# --- serve from cache if fresh ---

if _cached; then
    cat "$CACHE_FILE"
    exit 0
fi

# --- fetch ---

response=$(curl -sf --max-time 5 \
    -H "Authorization: Bearer $API_KEY" \
    -w '\n%{http_code}' \
    "${SYNTHETIC_QUOTA_URL:-https://api.synthetic.new/v2/quotas}" 2>/dev/null)
curl_status=$?

http_code=${response##*$'\n'}
body=${response%$'\n'*}

if [[ $curl_status -ne 0 || -z "$body" ]]; then
    case "$http_code" in
        401|403)
            # Bad or expired key: don't cache, it needs user action.
            _notice '#[fg=colour8]⚡ auth'
            exit 1
            ;;
        429)
            _notice '#[fg=colour8]⚡ rate'
            exit 1
            ;;
    esac
    _stale_or_dash
fi

response=$body

# --- parse ---

if ! command -v jq &>/dev/null; then
    _notice '#[fg=colour8]⚡ no jq'
    exit 1
fi

weekly_pct=$(printf '%s' "$response" | jq -r '
    .planWeeklyLimit.percentRemaining
    | if type == "number" then round else empty end')

if [[ ! "$weekly_pct" =~ ^[0-9]+$ ]]; then
    _stale_or_dash
fi

weekly_color=$(_pct_color "$weekly_pct")

_output "#[fg=colour8]⚡ #[fg=${weekly_color}]${weekly_pct}%#[fg=colour8]/wk"
