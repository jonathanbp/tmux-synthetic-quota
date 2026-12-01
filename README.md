# tmux-synthetic-quota

A tiny shell script that shows your [Synthetic](https://synthetic.new) API quota in the tmux status bar.

```
⚡ 89%/wk  14:22
```

- Green  when ≥ 60 % remaining
- Yellow when 25–59 % remaining
- Red    when < 25 % remaining
- Results cached for 5 minutes (`/quotas` calls are free and don't count against your quota)
- Failures are never cached: the last good value stays visible, otherwise `⚡ --` is shown

### Status meanings

| Status | Meaning |
| --- | --- |
| `⚡ 89%/wk` | Weekly plan quota remaining |
| `⚡ --` | No data yet (network error or unexpected response) |
| `⚡ auth` | API key rejected (401/403) |
| `⚡ rate` | Rate limited (429) |
| `⚡ no key` | No API key found |

Set `SYNTHETIC_QUOTA_URL` to override the endpoint (default `https://api.synthetic.new/v2/quotas`).

## Requirements

- tmux
- curl
- jq

## Setup

### 1. Set your API key

Either export it in your shell profile:

```bash
export SYNTHETIC_API_KEY="sk-..."
```

Or write it to a file (no trailing newline):

```bash
mkdir -p ~/.config/synthetic
printf 'sk-...' > ~/.config/synthetic/api_key
chmod 600 ~/.config/synthetic/api_key
```

### 2. Install the script

```bash
make install
# installs to ~/.local/bin/tmux-synthetic-quota
```

### 3. Update your tmux.conf

Add `#($HOME/.local/bin/tmux-synthetic-quota)` to `status-right`, just before the clock:

```tmux
set -g status-interval 60
set -g status-right '#{prefix_highlight} #[fg=colour234,bg=colour234]#($HOME/.local/bin/tmux-synthetic-quota) #[fg=colour1,bg=colour234] %H:%M '
set -g status-right-length 60
```

Then reload tmux:

```bash
tmux source ~/.tmux.conf
```

## Uninstall

```bash
make uninstall
```
