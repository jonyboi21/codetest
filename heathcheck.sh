!/bin/bash
# healthcheck.sh - Ubuntu 24.04 system health check (disk/memory/services)
# Features (bonus): --quiet, logging to /var/log/healthcheck.log, color output
# Usage: ./healthcheck.sh [--quiet] [service1 service2 ...]
# Defaults: ssh cron

set -u

QUIET=0
LOG_FILE="/var/log/healthcheck.log"
WARN_COUNT=0
FAIL_COUNT=0

# ---------- Helpers ----------
# this checks if stout is readable for a human below makes sure tput doesn't make the system crash....
# if terminal supports colors we define color variable for /ok/warn/fail/reset otherwise empty strings
supports_color() { [[ -t 1 ]] && command -v tput >/dev/null 2>&1 && [[ "$(tput colors 2>/dev/null || echo 0)" -ge 8 ]]; }
if supports_color; then
  C_OK="$(tput setaf 2)"; C_WARN="$(tput setaf 3)"; C_FAIL="$(tput setaf 1)"; C_RESET="$(tput sgr0)"
else
  C_OK=""; C_WARN=""; C_FAIL=""; C_RESET=""
fi
# returns timestamp string in this format YYYY-MM-DD HH:MM:S
stamp() { date +"%Y-%m-%d %H:%M:%S"; }
##appends a timestamped line to the log file

#checks if it can write to the log direcory or file + appends timestamp message to log
log_line() {
  local line="$1" 
  if [[ -w "$(dirname "$LOG_FILE")" ]] || [[ -w "$LOG_FILE" ]] 2>/dev/null; then. #silences erors if null so logging failure doesn't break health check
    printf "[%s] %s\n" "$(stamp)" "$line" >> "$LOG_FILE" 2>/dev/null || true
  fi
}
#Prints to stout and logs the same message
print_line() {
  local line="$1"
  echo -e "$line" #allows color escape sequences to render
  log_line "$(echo -e "$line" | sed 's/\x1b\[[0-9;]*m//g')" # strip ANSI in logs
}

status_tag() { #maps a severity level to a color {Tag} string
  local lvl="$1" # OK WARNING CRITICAL FAIL
  case "$lvl" in
    OK)       echo "${C_OK}[OK]${C_RESET}" ;;
    WARNING)  echo "${C_WARN}[WARNING]${C_RESET}" ;;
    CRITICAL) echo "${C_FAIL}[CRITICAL]${C_RESET}" ;;
    FAIL)     echo "${C_FAIL}[FAIL]${C_RESET}" ;; 
    *)        echo "[$lvl]" ;;
  esac
}

# ---------- Args ----------
SERVICES=() #Initializes an array for service name
for arg in "$@"; do #Interates over all CLI arguements
  case "$arg" in #arguments parsing
    --quiet) QUIET=1 ;;
    -h|--help) #prints usage via heredoc and exits 0
      cat <<EOF
Usage: $0 [--quiet] [service1 service2 ...]
Defaults: ssh cron
EOF
      exit 0
      ;;
    *) SERVICES+=("$arg") ;; #anything else will be treatd as a service name appended to services
  esac
done #ends arg loop

if [[ ${#SERVICES[@]} -eq 0 ]]; then #Default services 
  SERVICES=(ssh cron) #if no services prodivded Ubuntu-specifc defaults ssh and cron
fi

# ---------- Header ----------
TITLE="SYSTEM HEALTH CHECK - $(stamp)" #Builds header title string
SEP="========================================" #Separator line used in header/footer
print_line "$SEP". #output header lines and a blank line
print_line "  $TITLE"
print_line "$SEP"
print_line ""

# ---------- Disk ----------
print_line "-- DISK USAGE --" #Disk section header
# Exclude tmpfs/devtmpfs per requirements
while read -r fs size used avail usep mount; do #reads filesystem rows from a process substitution
  # usep like "45%" -> int
  pct="${usep%\%}"
  lvl="OK" #below is the threshold logic
  if [[ "$pct" -ge 95 ]]; then
    lvl="CRITICAL"; ((FAIL_COUNT++))
  elif [[ "$pct" -ge 80 ]]; then
    lvl="WARNING"; ((WARN_COUNT++))
  fi

  # Quiet mode: only show WARNING/CRITICAL...if quiet mode is enable and disk entry is okay skip printing it
  if [[ "$QUIET" -eq 1 && "$lvl" == "OK" ]]; then
    continue
  fi
#formate a neat column output with filestystem, mountpoint, percent, status tag
  print_line "$(printf "%-12s %-12s %4s  %s" "$fs" "$mount" "$usep" "$(status_tag "$lvl")")"
done < <(df -P --exclude-type=tmpfs --exclude-type=devtmpfs | awk 'NR>1 {print $1, $2, $3, $4, $5, $6}')
print_line ""
# End disk loop with done
# ---------- Memory ----------
print_line "-- MEMORY --"
# Use free -b to compute accurate percent; display human-ish
read -r mem_total mem_used mem_free mem_shared mem_buffcache mem_available < <(free -b | awk '/^Mem:/ {print $2,$3,$4,$5,$6,$7}') # read memory stats from free -b
# Avoid division by zero
if [[ "${mem_total:-0}" -gt 0 ]]; then
  avail_pct=$(( mem_available * 100 / mem_total ))
else
  avail_pct=0
fi

human_bytes() {
  local b="$1"
  if [[ "$b" -ge 1073741824 ]]; then
    printf "%.1fGB" "$(awk -v x="$b" 'BEGIN{printf x/1073741824}')"
  else
    printf "%.0fMB" "$(awk -v x="$b" 'BEGIN{printf x/1048576}')"
  fi
}

mem_lvl="OK"
if [[ "$avail_pct" -lt 10 ]]; then
  mem_lvl="WARNING"; ((WARN_COUNT++))
fi

if [[ "$QUIET" -eq 0 || "$mem_lvl" != "OK" ]]; then
  print_line "Total: $(human_bytes "$mem_total") | Used: $(human_bytes "$mem_used") | Available: $(human_bytes "$mem_available") (${avail_pct}%)  $(status_tag "$mem_lvl")"
fi
print_line ""

# ---------- Services ----------
print_line "-- SERVICES --"
for svc in "${SERVICES[@]}"; do
  # systemctl is-active returns non-zero when inactive/failed
  if systemctl is-active --quiet "$svc"; then
    lvl="OK"
    state="active"
  else
    lvl="FAIL"
    state="$(systemctl is-active "$svc" 2>/dev/null || echo "inactive")"
    ((FAIL_COUNT++))
  fi

  if [[ "$QUIET" -eq 1 && "$lvl" == "OK" ]]; then
    continue
  fi

  print_line "$(printf "%-10s %-10s %s" "$svc" "$state" "$(status_tag "$lvl")")"
done
print_line ""

# ---------- Summary / Exit ----------
print_line "$SEP"
print_line "Summary: ${WARN_COUNT} warning(s), ${FAIL_COUNT} failure(s)"
print_line "$SEP"

if [[ "$WARN_COUNT" -gt 0 || "$FAIL_COUNT" -gt 0 ]]; then
  exit 1
fi
exit 0
