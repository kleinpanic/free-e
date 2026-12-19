#!/usr/bin/env bash
set -euo pipefail
# bc prints '.' decimals; make bash's printf parse them the same way in any locale
export LC_NUMERIC=C

###############################################################################
#                             free.sh v1.0                                    #
#   Linux-style `free` clone + optional pretty vm_stat (-v 1|2)               #
###############################################################################

# ──────── 1) Dependencies ─────────────────────────────────────────────────────
for cmd in bc vm_stat sysctl awk sed printf; do
  command -v "$cmd" >/dev/null 2>&1 ||
    { echo "Error: this script requires '$cmd'." >&2; exit 1; }
done

# ──────── 2) Defaults & usage ─────────────────────────────────────────────────
unit="k"            # b=bytes, k=kibi, m=mebi, g=gibi
use_si=false        # true → powers of 1000
human=false         # true → auto-scale suffix
show_total=false    # true → print Total: line
interval=""         # if non-empty, loop every $interval seconds
vm_level=0          # 0=no vm_stat, 1=brief, 2=verbose

usage(){
  cat <<EOF

___________                               ___________
\_   _____/______   ____   ____           \_   _____/
 |    __) \_  __ \_/ __ \_/ __ \   ______  |    __)_ 
 |     \   |  | \/\  ___/\  ___/  /_____/  |        \
 \___  /   |__|    \___  >\___  >         /_______  /
     \/                \/     \/                  \/ 

	  free-e v1.0 — a Linux-style free(1) clone for macOS
	  Author: Klein Panic (2025)

Usage: $0 [options]
  -b, --bytes          display in bytes
  -k, --kibi           display in KiB (default)
  -m, --mebi           display in MiB
  -g, --gibi           display in GiB
      --si             use SI units (powers of 1000)
  -h, --human          human-readable (auto scale: K/M/G/T)
  -t, --total          show "Total:" line
  -s, --seconds SEC    repeat every SEC seconds
  -v, --vm_stat [1|2]  pretty-print vm_stat:
                         1 → grouped counters only
                         2 → + summary + legend
EOF
  exit 1
}

# ──────── 3) Parse flags ──────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    -b|--bytes)    unit="b"; shift ;;
    -k|--kibi)     unit="k"; shift ;;
    -m|--mebi)     unit="m"; shift ;;
    -g|--gibi)     unit="g"; shift ;;
    --si)          use_si=true; shift ;;
    -h|--human)    human=true; shift ;;
    -t|--total)    show_total=true; shift ;;
    -s|--seconds)  [[ ${2:-} =~ ^[0-9]+(\.[0-9]+)?$ ]] || usage
                   interval="$2"; shift 2 ;;
    -v|--vm_stat)  [[ ${2:-} =~ ^[12]$ ]] || usage
                   vm_level="$2"; shift 2 ;;
    *)             usage ;;
  esac
done

# ──────── 4) Compute unit divider ─────────────────────────────────────────────
if $use_si; then
  case $unit in
    b) divider=1;; k) divider=1000;; m) divider=1000000;; g) divider=1000000000;;
  esac
else
  case $unit in
    b) divider=1;; k) divider=1024;; m) divider=1048576;; g) divider=1073741824;;
  esac
fi

# ──────── 5) Human-readable helper ────────────────────────────────────────────
human_fmt(){
  local bytes=$1 base=1024
  $use_si && base=1000
  local Ti=$((base**4)) Gi=$((base**3)) Mi=$((base**2)) Ki=$base
  if   (( bytes >= Ti )); then printf "%.1fT" "$(bc -l <<<"$bytes/$Ti")"
  elif (( bytes >= Gi )); then printf "%.1fG" "$(bc -l <<<"$bytes/$Gi")"
  elif (( bytes >= Mi )); then printf "%.1fM" "$(bc -l <<<"$bytes/$Mi")"
  elif (( bytes >= Ki )); then printf "%.1fK" "$(bc -l <<<"$bytes/$Ki")"
  else printf "%dB" "$bytes"; fi
}

format(){
  local b=$1
  if $human; then human_fmt "$b"
  else        printf "%d" $(( b/divider )); fi
}

# vm_stat counts pages in its own page size (printed in its header); use that,
# falling back to hw.pagesize, so counts and page size always match.
vm_page_size(){
  local ps
  ps=$(sed -n 's/.*page size of \([0-9][0-9]*\) bytes.*/\1/p' <<<"$1")
  [[ -n $ps ]] || ps=$(sysctl -n hw.pagesize)
  echo "$ps"
}

# ──────── 6) free-style display ───────────────────────────────────────────────
display_free(){
  # RAM
  local page_size total_bytes vm_output
  total_bytes=$(sysctl -n hw.memsize)
  vm_output=$(vm_stat)
  page_size=$(vm_page_size "$vm_output")

  # helper: last field, strip dot
  get_val(){
    echo "$vm_output" | awk -v key="$1" \
      '$0 ~ "^"key":" { gsub(/\./,"",$NF); print $NF }'
  }

  # pages → bytes
  local pf pa pi ps pw pc pb pp
  pf=$(get_val "Pages free");      ps=$(get_val "Pages speculative")
  pa=$(get_val "Pages active");    pi=$(get_val "Pages inactive")
  pw=$(get_val "Pages wired down"); pc=$(get_val "Pages occupied by compressor")
  pb=$(get_val "File-backed pages"); pp=$(get_val "Pages purgeable")

  local free_bytes used_bytes buffcache_bytes available_bytes shared_bytes
  free_bytes=$(( (pf+ps)*page_size ))
  used_bytes=$(( (pa+pi+pw+pc)*page_size ))
  buffcache_bytes=$(( (pb+pp)*page_size ))
  available_bytes=$(( free_bytes+buffcache_bytes ))
  shared_bytes=0   # not exposed

  # swap: parse t,u,f with lowercase and print via awk
  local swap_raw swap_total_f swap_used_f swap_free_f
  swap_raw=$(sysctl -n vm.swapusage)
  read -r swap_total_f swap_used_f swap_free_f < <(
    awk '{
      for(i=1;i<NF;i++){
        if($i=="total" && $(i+1)=="=") t=$(i+2)
        if($i=="used"  && $(i+1)=="=") u=$(i+2)
        if($i=="free"  && $(i+1)=="=") f=$(i+2)
      }
      gsub(/M/,"",t); gsub(/M/,"",u); gsub(/M/,"",f)
      print t, u, f
    }' <<<"$swap_raw"
  )

  # mb→bytes via bc
  local swap_total_bytes swap_used_bytes swap_free_bytes
  swap_total_bytes=$(bc <<<"scale=0; $swap_total_f*1024*1024/1")
  swap_used_bytes=$(bc  <<<"scale=0; $swap_used_f *1024*1024/1")
  swap_free_bytes=$(bc  <<<"scale=0; $swap_free_f *1024*1024/1")

  # print free
  printf "%-7s %10s %10s %10s %10s %12s %12s\n" \
    "" total used free shared "buff/cache" available
  printf "%-7s %10s %10s %10s %10s %12s %12s\n" \
    "Mem:" \
    "$(format "$total_bytes")" \
    "$(format "$used_bytes")" \
    "$(format "$free_bytes")" \
    "$(format "$shared_bytes")" \
    "$(format "$buffcache_bytes")" \
    "$(format "$available_bytes")"
  printf "%-7s %10s %10s %10s\n" \
    "Swap:" \
    "$(format "$swap_total_bytes")" \
    "$(format "$swap_used_bytes")" \
    "$(format "$swap_free_bytes")"

  if $show_total; then
    local tot_b tot_u tot_f
    tot_b=$(( total_bytes+swap_total_bytes ))
    tot_u=$(( used_bytes +swap_used_bytes ))
    tot_f=$(( free_bytes +swap_free_bytes ))
    printf "%-7s %10s %10s %10s\n" \
      "Total:" \
      "$(format "$tot_b")" \
      "$(format "$tot_u")" \
      "$(format "$tot_f")"
  fi
}

# ──────── 7) pretty vm_stat ──────────────────────────────────────────────────
display_vmstat(){
  local lvl=$1 page_size vm_output entries name val idx
  vm_output=$(vm_stat)
  page_size=$(vm_page_size "$vm_output")

  # split into lines
  IFS=$'\n' read -r -d '' -a entries < <(printf "%s\n" "$vm_output" | tail -n +2 && printf '\0')

  # build arrays
  declare -a names values
  for line in "${entries[@]}"; do
    name=${line%%:*}
    name=${name//\"/}   # vm_stat quotes some keys, e.g. "Translation faults"
    val=${line##* }
    val=${val%.}
    names+=("$name"); values+=("$val")
  done

  get_idx(){
    for i in "${!names[@]}"; do
      [[ "${names[i]}" == "$1" ]] && echo "$i" && return
    done
    echo -1
  }

  # categories
  local mem_keys=( "Pages free" "Pages active" "Pages inactive" \
    "Pages speculative" "Pages purgeable" "Pages wired down" \
    "File-backed pages" "Anonymous pages" \
    "Pages stored in compressor" "Pages occupied by compressor" )
  local fault_keys=( "Translation faults" "Pages copy-on-write" \
    "Pages zero filled" "Pages reactivated" "Pages purged" )
  local io_keys=( "Decompressions" "Compressions" "Pageins" \
    "Pageouts" "Swapins" "Swapouts" )

  echo
  printf "VM_STAT (page size: %d bytes)\n" "$page_size"
  printf '─%.0s' {1..60}; echo

  # section printer
  print_section(){
    printf "\n%s\n" "$1"
    printf "%-32s %10s %10s\n" "Metric" "Pages" "MiB"
    for key in "${@:2}"; do
      idx=$(get_idx "$key")
      (( idx<0 )) && continue
      p=${values[idx]}
      m=$(bc <<<"scale=0; $p*$page_size/1048576/1")
      printf "%-32s %10s %10s\n" "$key" "$p" "$m"
    done
  }

  print_section "Memory Pages:" "${mem_keys[@]}"
  print_section "Fault Counters:" "${fault_keys[@]}"
  print_section "Page I/O:" "${io_keys[@]}"

  if (( lvl==2 )); then
    echo
    printf "Summary (free):\n"
    display_free
    echo
    printf "Legend:\n%s\n" \
" Memory Pages: free/speculative as free; active/inactive as used; wired locked; purgeable/discardable.
 Fault Counters: VM faults, COW, zero-fill, reactivation, purges.
 Page I/O: pageins/pageouts & swapins/swapouts & (de)compressions."
  fi
}

# ──────── 8) main ────────────────────────────────────────────────────────────
main(){
  display_free
  # an if (not `&&`) so main returns 0 under `set -e` when -v is not given
  if (( vm_level>0 )); then display_vmstat "$vm_level"; fi
}

if [[ -n "$interval" ]]; then
  while true; do main; sleep "$interval"; done
else
  main
fi

