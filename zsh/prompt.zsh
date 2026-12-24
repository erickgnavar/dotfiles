# A small Pure-style prompt with asynchronous Git/JJ and Kubernetes checks; no fetches.
autoload -Uz add-zsh-hook
zmodload zsh/datetime
zmodload zsh/zpty
zmodload zsh/zselect

# Build literal prompt text, not through shell substitutions.
unsetopt promptsubst

# Use the previous cleanup function when sourcing this file again.
if [[ -n ${functions[_pure_cleanup]-} ]]; then
  _pure_cleanup
fi

_pure_cleanup() {
  # zpty children inherit zshexit hooks but must not stop sibling workers.
  [[ -o interactive ]] || return 0
  local worker fd
  for worker in git kube; do
    [[ -n ${1-} && $1 != "$worker" ]] && continue
    fd=${_pure_fds[$worker]-}
    [[ -n $fd ]] || continue
    zle -F "$fd"
    # zpty deletes the worker and signals its entire process group.
    zpty -d "_pure_${worker}_worker" 2>/dev/null
    unset "_pure_fds[$worker]" "_pure_outputs[$worker]"
  done
}

typeset -gA _pure_fds=() _pure_outputs=() _pure_checked=()
_pure_git=''
_pure_kube=''
_pure_kubeconfig=''
_pure_pwd=''

_pure_kube_refresh() {
  _pure_kube=''
  unset '_pure_checked[kube]'
  [[ -n ${_pure_fds[kube]-} ]] && _pure_cleanup kube
}

_pure_render() {
  local nix_shell='' ssh_identity=''
  # Show the remote identity using native Zsh prompt expansions.
  if [[ -n ${SSH_CONNECTION-} || -n ${SSH_TTY-} ]]; then
    ssh_identity='%F{242}%n@%m%f '
  fi
  # nix-shell and nix develop set IN_NIX_SHELL (usually pure or impure).
  [[ -n ${IN_NIX_SHELL-} ]] && nix_shell=' %F{cyan}nix-shell%f'
  PROMPT=$'\n'"${ssh_identity}"'%F{blue}%~%f'
  PROMPT+="${_pure_git}${_pure_kube}${nix_shell}${_pure_duration}"
  PROMPT+=$'\n'"%F{${_pure_color}}❯%f "
  RPROMPT=''
}

_pure_ready() {
  local worker=git result
  [[ $1 == ${_pure_fds[kube]-} ]] && worker=kube
  [[ $1 == ${_pure_fds[$worker]-} ]] || return
  local name="_pure_${worker}_worker"
  # A closed writer can report hup while its final result is still buffered.
  if [[ -z ${2-} || ${2-} == hup ]] && zpty -rt "$name" result; then
    result=${_pure_outputs[$worker]-}$result
    if [[ $result != *$'\n' ]]; then
      _pure_outputs[$worker]=$result
      [[ -n ${2-} ]] && _pure_cleanup "$worker"
      return 0
    fi
    result=${result%$'\n'}
    result=${result%$'\r'}
    if [[ $PWD == "$_pure_pwd" ]] &&
      { [[ $worker == git ]] ||
        [[ ${parameters[KUBECONFIG]-}:${KUBECONFIG-} == "$_pure_kubeconfig" ]]; }; then
      if [[ $worker == git ]]; then
        _pure_git=$result
      else
        _pure_kube=$result
      fi
      # Render on the next prompt; an async redraw can erase background output.
      _pure_checked[$worker]=$EPOCHSECONDS
    fi
  elif [[ -z ${2-} ]] && zpty -t "$name"; then
    # No complete result yet; wait for the next readable event.
    return
  fi
  _pure_cleanup "$worker"
}

_pure_worker() {
  # Keep child commands in this worker's isolated process group.
  unsetopt monitor
  trap - HUP
  if [[ $1 == git ]]; then
    local git_state line git_dir operation oid branch='' dirty='' details=''
    local ahead=0 behind=0
    local repo_dir=$PWD jj_state jj_change jj_dirty jj_conflict jj_bookmarks
    # Use the nearest repository; JJ wins when .jj and .git are colocated.
    while [[ $repo_dir != / && ! -e $repo_dir/.jj && ! -e $repo_dir/.git ]]; do
      repo_dir=${repo_dir:h}
    done
    # Never snapshot or update the working copy just to render the prompt.
    if [[ -d $repo_dir/.jj ]] && command -v jj >/dev/null 2>&1 &&
      jj_state=$(command jj --ignore-working-copy --color=never --no-pager log -G -r @ \
        -T 'change_id.short(8) ++ " " ++ if(empty, "0", "1") ++ " " ++
          if(conflict, "1", "0") ++ " " ++ local_bookmarks.map(|b| b.name()).join(", ")' \
        2>/dev/null); then
      # Bookmark names must not introduce prompt escapes or extra lines.
      IFS=' ' read -r jj_change jj_dirty jj_conflict jj_bookmarks \
        <<<"${jj_state//[[:cntrl:]]/ }"
      details=' %F{242}'
      [[ -n $jj_bookmarks ]] && details+="${jj_bookmarks//\%/%%} "
      details+="jj(${jj_change})"
      [[ $jj_dirty == 1 ]] && details+='%F{218}*'
      details+='%f'
      [[ $jj_conflict == 1 ]] && details+=' %F{yellow}conflict%f'
    # Read branch, dirtiness and local upstream counts from one status snapshot.
    elif git_state=$(GIT_OPTIONAL_LOCKS=0 command git status \
      --porcelain=v2 --branch --ahead-behind 2>/dev/null); then
      while IFS= read -r line; do
        case $line in
        '# branch.oid '*) oid=${line#\# branch.oid } ;;
        '# branch.head '*) branch=${line#\# branch.head } ;;
        '# branch.ab '*) read -r ahead behind <<<"${line#\# branch.ab }" ;;
        # Headers precede file records; one changed file is enough.
        [12u?]' '*)
          dirty='%F{218}*%F{242}'
          break
          ;;
        esac
      done <<<"$git_state"
      if [[ $branch == '(detached)' ]]; then
        branch=$(command git rev-parse --short "$oid" 2>/dev/null) || branch=$oid
      fi
      # Escape prompt sequences in branch names (for example, a literal %).
      details=" %F{242}git(${branch//\%/%%})${dirty}"
      ((ahead > 0)) && details+=" ↑${ahead#+}"
      ((behind < 0)) && details+=" ↓${behind#-}"
      details+='%f'
      # Resolve per-worktree metadata; rebase can also leave CHERRY_PICK_HEAD.
      if git_dir=$(command git rev-parse --absolute-git-dir 2>/dev/null); then
        operation=''
        if [[ -d $git_dir/rebase-merge || -d $git_dir/rebase-apply ]]; then
          operation=rebase
        elif [[ -f $git_dir/MERGE_HEAD ]]; then
          operation=merge
        elif [[ -f $git_dir/CHERRY_PICK_HEAD ]]; then
          operation=cherry-pick
        fi
        [[ -n $operation ]] && details+=" %F{yellow}${operation}%f"
      fi
    fi
    print -r -- "$details"
  else
    local kube='' kube_context kube_display kube_project
    if command -v kubectl >/dev/null 2>&1; then
      kube_context=$(command kubectl config current-context 2>/dev/null)
      kube_context=${kube_context//[[:cntrl:]]/ }
      if [[ -n $kube_context ]]; then
        kube_display=$kube_context
        if [[ $kube_context == gke_*_*_* ]]; then
          kube_project=${kube_context#gke_}
          kube_project=${kube_project%%_*}
          kube_display="$kube_project/${kube_context#*_*_*_}"
        fi
        if [[ ${kube_context:l} == *prod* ]]; then
          kube=" %F{red}k8s(${kube_display//\%/%%})%f"
        else
          kube=" %F{cyan}k8s(${kube_display//\%/%%})%f"
        fi
      fi
    fi
    print -r -- "$kube"
  fi
}

_pure_head_start() {
  # Give Git/JJ and Kubernetes up to 120 ms total on startup or directory change.
  local timestamp fraction fd
  local -i now deadline=0 timeout
  local -A ready
  while ((${#_pure_fds})); do
    # zselect takes centiseconds; keep the deadline in the same units.
    timestamp=$EPOCHREALTIME
    fraction=${timestamp#*.}
    now=$((${timestamp%.*} * 100 + 10#${fraction:0:2}))
    ((deadline)) || deadline=$((now + 12))
    timeout=$((deadline - now))
    ((timeout > 0)) || break
    zselect -t "$timeout" -A ready "${_pure_fds[@]}" || break
    for fd in "${_pure_fds[@]}"; do
      [[ -n ${ready[$fd]-} ]] && _pure_ready "$fd"
    done
  done
}

_pure_start() {
  # Include the export flag: kubectl sees only exported values.
  local kubeconfig=${parameters[KUBECONFIG]-}:${KUBECONFIG-} directory_changed=0
  if [[ $PWD != "$_pure_pwd" ]]; then
    directory_changed=1
    _pure_cleanup
    _pure_git=''
    _pure_checked=()
    _pure_pwd=$PWD
  fi
  if [[ $kubeconfig != "$_pure_kubeconfig" ]]; then
    _pure_kube_refresh || :
    _pure_kubeconfig=$kubeconfig
  fi

  local worker name
  for worker in git kube; do
    [[ -n ${_pure_fds[$worker]-} ]] && continue
    # Cache completed checks for five seconds, including empty results.
    ((EPOCHSECONDS - ${_pure_checked[$worker]:-0} < 5)) && continue
    name="_pure_${worker}_worker"
    if zpty -b "$name" _pure_worker "$worker"; then
      _pure_fds[$worker]=$REPLY
      zle -F "$REPLY" _pure_ready
    fi
  done
  if ((directory_changed)); then
    _pure_head_start
  fi
}

_pure_preexec() {
  _pure_started=$EPOCHSECONDS
}

_pure_precmd() {
  local exit_code=$? elapsed days hours minutes duration=''
  _pure_color=magenta
  _pure_duration=''

  if ((exit_code != 0)); then
    _pure_color=red
  fi
  if [[ -n ${_pure_started-} ]]; then
    elapsed=$((EPOCHSECONDS - _pure_started))
    if ((elapsed >= 5)); then
      days=$((elapsed / 86400))
      hours=$((elapsed / 3600 % 24))
      minutes=$((elapsed / 60 % 60))
      ((days > 0)) && duration+="${days}d "
      ((hours > 0)) && duration+="${hours}h "
      ((minutes > 0)) && duration+="${minutes}m "
      duration+="$((elapsed % 60))s"
      _pure_duration=" %F{yellow}${duration}%f"
    fi
  fi
  unset _pure_started

  _pure_start
  _pure_render
}

# add-zsh-hook avoids duplicate registrations when reloading .zshrc.
add-zsh-hook preexec _pure_preexec
add-zsh-hook precmd _pure_precmd
add-zsh-hook zshexit _pure_cleanup
