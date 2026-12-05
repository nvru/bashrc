#!/usr/bin/env bash

# =========================
# Interactive shell check
# =========================

[[ $- != *i* ]] && return
[[ -n $PS1 ]] || return

# =========================
# PATH setup
# =========================

path_add() {
	local p=$1 dir=${2:-after} var=${3:-PATH} arr
	[[ -z $p || $p == *:* ]] && {
		echo "path_add: invalid: '$p'" >&2
		return 1
	}
	IFS=: read -ra arr <<<"${!var}:"
	[[ $dir == before ]] && arr=("$p" "${arr[@]}") || arr+=("$p")
	local IFS=:
	read -r "${var?}" <<<"${arr[*]}"
}

path_clean() {
	local var=${1:-PATH} arr newarr=() p
	declare -A seen
	IFS=: read -ra arr <<<"${!var}:"
	for p in "${arr[@]}"; do
		[[ -z $p || ${p:0:1} != '/' ]] && continue
		p=$(cd "$p" &>/dev/null && echo "$PWD")
		[[ -z $p || -n ${seen[$p]} ]] && continue
		seen[$p]=true
		newarr+=("$p")
	done
	local IFS=:
	read -r "${var?}" <<<"${newarr[*]}"
}

# User
for p in \
	"$HOME/bin:before" \
	"$HOME/.local/bin:before"; do
	path_add "${p%:*}" "${p##*:}"
done

# Languages & tools
for p in \
	"$HOME/.cargo/bin:before" \
	"$HOME/go/bin:before" \
	"$HOME/.pdtm/go/bin:before" \
	"$HOME/.local/share/mise/shims:before" \
	"$HOME/.local/share/nvim/mason/bin:before"; do
	path_add "${p%:*}" "${p##*:}"
done

# Compiler cache
for p in \
	"/usr/lib/ccache/bin:before" \
	"/usr/lib64/ccache:before" \
	"/usr/lib/ccache:before"; do
	path_add "${p%:*}" "${p##*:}"
done

# Misc / extra
for p in \
	"/opt/bin" \
	"/opt/homebrew/bin:before"; do
	path_add "${p%:*}" "${p##*:}"
done

# RubyGems
if command -v ruby >/dev/null 2>&1; then
	path_add "$(ruby -e 'print Gem.user_dir')/bin" before
else
	path_add "$HOME/.local/share/gem/ruby/bin" before
fi

# Termux
[[ -n "$TERMUX_VERSION" ]] && path_add "/data/data/com.termux/files/usr/bin" before

export PATH

# =========================
# Shell options
# =========================

export HISTTIMEFORMAT="%F %T "
export HISTCONTROL='ignoredups:erasedups:ignorespace'
PROMPT_COMMAND='history -a'
export HISTSIZE=5000
export HISTFILESIZE=5000

shopt -s histappend 2>/dev/null
shopt -s cdspell 2>/dev/null
shopt -s dirspell 2>/dev/null
shopt -s checkwinsize 2>/dev/null
shopt -s extglob 2>/dev/null
shopt -s autocd 2>/dev/null

# =========================
# Source
# =========================

[[ -f /usr/share/bash-completion/bash_completion ]] && source /usr/share/bash-completion/bash_completion
[[ -f /etc/bash_completion ]] && source /etc/bash_completion

for f in \
	/opt/homebrew/opt/fzf/shell/key-bindings.bash \
	/opt/homebrew/opt/fzf/shell/completion.bash \
	/usr/local/opt/fzf/shell/key-bindings.bash \
	/usr/local/opt/fzf/shell/completion.bash \
	/usr/share/fzf/key-bindings.bash \
	/usr/share/fzf/completion.bash \
	/usr/share/doc/fzf/examples/key-bindings.bash \
	/usr/share/doc/fzf/examples/completion.bash; do
	[[ -f $f ]] && source "$f"
done

# =========================
# Exports
# =========================

export LD_PRELOAD=""
if command -v nvim >/dev/null 2>&1; then
	export EDITOR="nvim"
	export VISUAL="nvim"
	export MANPAGER="nvim +Man!"
else
	export EDITOR="vim"
	export VISUAL="vim"
	export MANPAGER="less"
fi

unset LS_COLORS
export GREP_COLORS='mt=1;36'
export HISTSIZE=5000
export HISTFILESIZE=5000
export CLICOLOR=1
export TIMEFMT=$'\nreal\t%E\nuser\t%U\nsys\t%S\ncpu\t%P'
# export TZ=''
export FZF_DEFAULT_OPTS="--height 40% --layout=reverse --border --info=inline"

if command -v fd >/dev/null 2>&1; then
	export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
	export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
	export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
fi

if [ -z "${TERM:-}" ] || ! infocmp "$TERM" >/dev/null 2>&1; then
	for t in xterm-256color xterm screen-256color screen vt100 dumb; do
		if command -v infocmp >/dev/null 2>&1 &&
			infocmp "$t" >/dev/null 2>&1; then
			TERM="$t"
			export TERM
			break
		fi
	done
fi

if [ -z "${TERM:-}" ]; then
	TERM=dumb
	export TERM
fi

# =========================
# Prompt
# =========================

red='\[\e[31m\]'
green='\[\e[32m\]'
blue='\[\e[34m\]'
reset='\[\e[0m\]'

blue_soft='\[\e[38;5;75m\]'
light_green='\[\e[38;5;113m\]'
light_purple='\[\e[38;5;189m\]'

[[ $EUID -eq 0 ]] && prompt_symbol='#' || prompt_symbol='$'

# Theme: BASHRC_THEME if set, otherwise guess from the session.
if [[ -z ${BASHRC_THEME:-} ]]; then
	case "${XDG_SESSION_DESKTOP:-${XDG_CURRENT_DESKTOP:-}}" in
	i3 | dwm) BASHRC_THEME=ash ;;
	*[Kk][Dd][Ee]*) BASHRC_THEME=dev ;;
	esac
fi

case "${BASHRC_THEME:-ash}" in
ash)
	PS1="\w\$(git_branch) ${prompt_symbol} "
	;;
tokyonight)
	PS1="${blue_soft}\u@\h ${light_green}\w ${light_purple}${prompt_symbol} ${reset}"
	;;
default)
	PS1="${green}\u@\h${reset} ${blue}\w${reset} ${prompt_symbol} "
	# PS1="${green}\u${reset} in ${blue}\w${reset} ${prompt_symbol} "
	;;
root)
	PS1="\u@\h: ${red}\w ${reset}${prompt_symbol} ${reset}"
	export LS_COLORS='di=01;31:ln=01;37:so=01;31:pi=31:ex=01;31:bd=31:cd=31:*.tar=31:*.tgz=31:*.zip=31:*.gz=31:*.7z=31:*.jpg=37:*.jpeg=37:*.png=37:*.gif=37:*.mp3=31:*.mp4=31:*.mkv=31:*.pdf=37'
	;;
red)
	export VIRTUAL_ENV_DISABLE_PROMPT=1
	PS1='\[\e[0;31m\]${VIRTUAL_ENV:+[\[\e[1;37m\]${VIRTUAL_ENV##*/}\[\e[0;31m\]]-}[\[\e[1;37m\]\u\[\e[0;90m\]@\[\e[1;37m\]\h\[\e[0;31m\]]-\[\e[0;31m\][\[\e[1;37m\]\w\[\e[0;31m\]]\n\[\e[0;31m\]>>>\[\e[0m\] '
	# PS1='\[\e[0;31m\][\[\e[1;37m\]\u\[\e[0;90m\]@\[\e[1;37m\]\h\[\e[0;31m\]]-\[\e[0;31m\][\[\e[1;37m\]\w\[\e[0;31m\]]\n\[\e[0;31m\]>>>\[\e[0m\] '
	export LS_COLORS='di=01;31:ln=01;37:so=01;31:pi=31:ex=01;31:bd=31:cd=31:*.tar=31:*.tgz=31:*.zip=31:*.gz=31:*.7z=31:*.jpg=37:*.jpeg=37:*.png=37:*.gif=37:*.mp3=31:*.mp4=31:*.mkv=31:*.pdf=37'
	;;
blackarch_zsh)
	PS1='\[\e[1;34m\][\[\e[0;36m\]\u\[\e[0;90m\]@\[\e[0;36m\]\h\[\e[1;34m\]]-\[\e[1;34m\][\[\e[0;37m\]\w\[\e[1;34m\]]\n\[\e[1;36m\]>>>\[\e[0m\] '
	;;
blackarch)
	PS1='\[\e[1;34m\][ \[\e[0;36m\]\H \[\e[0;37m\]\w\[\e[1;34m\] ]\[\e[0;36m\]\$ \[\e[0m\]'
	;;
dev)
	PS1="\[\e[38;5;111m\]\w\[\e[38;5;141m\]\$(git_branch)\[\e[0m\]\n\[\e[38;5;111m\]❯ \[\e[0m\]"
	;;
starship)
	eval "$(starship init bash)"
	;;
*)
	echo "bashrc: unknown theme '${BASHRC_THEME}', using 'ash'" >&2
	PS1="\w\$(git_branch) ${prompt_symbol} "
	;;
esac

unset BASHRC_THEME

# =========================
# Aliases
# =========================

command -v doas >/dev/null 2>&1 && alias sudo='doas' root='doas env PATH="$PATH"' || alias root='sudo -E env "PATH=$PATH"'
command -v vim >/dev/null 2>&1 && alias vi="vim"

alias r="reset" c="clear" open="xdg-open"
alias ip='ip --color=auto' dir="dir --color=auto" vdir="vdir --color=auto"
alias fgrep="fgrep --color=auto" egrep="egrep --color=auto" grep='grep --color=auto'
alias dd="dd status=progress" cp="cp -i -v" rm="rm -i -v" mv="mv -i -v" shred="shred -zf"
alias df="df -h" free="free -h" du="du -h"
alias wget="wget -U 'noleak'" curl="curl --user-agent 'noleak'"
alias rot13="tr 'A-Za-z' 'N-ZA-Mn-za-m'"
alias yayf="yay -Slq | fzf --multi --preview 'yay -Sii {1}' --preview-window=down:75% | xargs -ro yay -S"

if command -v eza >/dev/null 2>&1 && eza --version >/dev/null 2>&1; then
	alias l='eza -lahg --icons --group-directories-first'
	alias ls='eza -g --icons --group-directories-first'
	alias sl='eza -g --icons --group-directories-first'
	alias ll='eza -lhg --icons --group-directories-first'
	alias la='eza -lahg --icons --group-directories-first'
	alias lt='eza --tree --icons'
	alias l2='eza --tree --level=2 --icons'
	alias l3='eza --tree --level=3 --icons'
	alias lnew='eza -lahg --sort=modified --icons'
	alias lold='eza -lahg --sort=modified --reverse --icons'
elif command -v exa >/dev/null 2>&1 && exa --version >/dev/null 2>&1; then
	alias l='exa -lahg --icons --group-directories-first'
	alias ls='exa -g --icons --group-directories-first'
	alias sl='exa -g --icons --group-directories-first'
	alias ll='exa -lhg --icons --group-directories-first'
	alias la='exa -lahg --icons --group-directories-first'
	alias lt='exa --tree --icons'
	alias l2='exa --tree --level=2 --icons'
	alias l3='exa --tree --level=3 --icons'
	alias lnew='exa -lahg --sort=modified --icons'
	alias lold='exa -lahg --sort=modified --reverse --icons'
else
	alias l='ls -lahg --color=auto --group-directories-first'
	alias ls='ls -g --color=auto --group-directories-first'
	alias sl='ls'
	alias ll='ls -lhg --color=auto --group-directories-first'
	alias la='ls -lahg --color=auto --group-directories-first'
	alias lt='tree -a --dirsfirst'
	alias l2='tree -a --dirsfirst -L 2'
	alias l3='tree -a --dirsfirst -L 3'
	alias lnew='ls -lahgt --color=auto --group-directories-first'
	alias lold='ls -lahgtr --color=auto --group-directories-first'
fi

# =========================
# Functions
# =========================

git_branch() {
	local branch
	branch=$(git branch --show-current 2>/dev/null)
	[[ -n $branch ]] && printf ' \xee\x82\xa0%s' "$branch"
	# [[ -n $branch ]] && printf " %s" "$branch"
}

vf() {
	local file
	file=$(fzf --preview "bat --color=always {} 2>/dev/null || cat {}") && ${EDITOR:-vim} "$file"
}

fkill() {
	local pid
	pid=$(ps -ef | sed 1d | fzf -m | awk '{print $2}')
	[[ -n $pid ]] && echo "$pid" | xargs kill -${1:-9}
}

colordiff() {
	local red green cyan reset
	red=$(tput setaf 1 2>/dev/null)
	green=$(tput setaf 2 2>/dev/null)
	cyan=$(tput setaf 6 2>/dev/null)
	reset=$(tput sgr0 2>/dev/null)

	diff -u "$@" | awk -v red="$red" -v green="$green" -v cyan="$cyan" -v reset="$reset" '
        /^\-/ { printf("%s", red) }
        /^\+/ { printf("%s", green) }
        /^@/ { printf("%s", cyan) }
        { print $0 reset }'

	return "${PIPESTATUS[0]}"
}

interfaces() {
	node <<-EOF
		var os = require('os');
		var i = os.networkInterfaces();
		Object.keys(i).forEach(function(name) {
			i[name].forEach(function(int) {
				if (int.family === 'IPv4') {
					console.log('%s: %s', name, int.address);
				}
			});
		});
	EOF
}

load() {
	node -p <<-EOF
		var os = require('os');
		var c = os.cpus().length;
		os.loadavg().map(function(l) {
			return (l/c).toFixed(2);
		}).join(' ');
	EOF
}

meminfo() {
	node <<-EOF
		var os = require('os');
		var free = os.freemem();
		var total = os.totalmem();
		var used = total - free;
		console.log('memory: %dmb / %dmb (%d%%)',
		    Math.round(used / 1024 / 1024),
		    Math.round(total / 1024 / 1024),
		    Math.round(used * 100 / total));
	EOF
}

mk() { mkdir -p nmap content creds misc exploits scripts vpn; }

rmk() {
	scrub -p dod "$1"
	shred -zun 10 -v "$1"
}

# =========================
# Shell integration
# =========================

command -v fzf >/dev/null 2>&1 && eval "$(fzf --bash)"
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"

_run_root() {
	if [ "$(id -u)" -eq 0 ]; then
		"$@"
	elif command -v doas >/dev/null 2>&1; then
		command doas "$@"
	elif command -v sudo >/dev/null 2>&1; then
		command sudo "$@"
	fi
}

if command -v nala >/dev/null 2>&1; then
	apt() { _run_root nala "$@"; }

	# only where sudo itself is real (not aliased to doas)
	if command -v sudo >/dev/null 2>&1 && ! alias sudo >/dev/null 2>&1; then
		sudo() {
			if [ "$1" = "apt" ]; then
				shift
				_run_root nala "$@"
			else
				command sudo "$@"
			fi
		}
	fi
fi

command -v cargo >/dev/null 2>&1 && [ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

[[ $TERM = linux && -f /usr/share/kbd/consolefonts/ter-119b.psf.gz ]] && setfont ter-119b

if command -v startx >/dev/null && [[ -z $DISPLAY && $XDG_VTNR = 1 ]]; then
	startx
fi

path_clean
