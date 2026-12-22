# do timezone conversions
tz_calc() {
  if [ $# -lt 1 ]; then
    echo "Usage: tz_calc <tz-dest> [<tm-str>] [<tz-orig>]" >&2
    return 1
  fi
  local tz_dest="$1"; shift
  local tm="${1:-now}"; [ $# -gt 0 ] && shift
  local tz_orig="${1:-:/etc/localtime}"; [ $# -gt 0 ] && shift
  # Override timezone in tm-str if we're specifying origin
  [ "$tz_orig" != ':/etc/localtime' ] && tm=$(date -d "$tm" "+%F %T")
  TZ="$tz_dest" date -d "$(TZ="$tz_orig" date -d "$tm" "+%F %T %z")" "$@"
}

# get the first day of the current month (a format string can be appended)
months_first_day() {
  date -d "-$(date +%d) days +1 day" "$@"
}

# get the last day of the current month (a format string can be appended)
months_last_day() {
  date -d "-$(date +%d) days +1 month" "$@"
}

# check if timestring is between 2 date-times
tbetween() {
  if [ $# -lt 2 ]; then
    echo "usage: tbetween <start-date> <end-date> [timestr (defaults to now)]" >&2
    return 1
  fi
  local strt endt s
  strt=$(date -d "$1" +%s) || return 1
  endt=$(date -d "$2" +%s) || return 1
  if [ -n "${3-}" ]; then
    s=$(date -d "$3" +%s) || return 1
  else
    s=$(date +%s)
  fi
  [ "$strt" -le "$s" ] && [ "$endt" -gt "$s" ]
}

tz() {
  local tm="${1:-now}"
  echo "raw time --- $(date -d "$tm" "+%F %T")"
  echo
  echo "** London"
  echo "   sf     -> [$(tz_calc America/Los_Angeles "$tm" Europe/London)]"
  echo "   nyc    -> [$(tz_calc America/New_York "$tm" Europe/London)]"
  echo "   arg    -> [$(tz_calc America/Argentina/Buenos_Aires "$tm" Europe/London)]"
  echo
  echo "** PT (SF)"
  echo "   london -> [$(tz_calc Europe/London "$tm" America/Los_Angeles)]"
  echo "   nyc    -> [$(tz_calc America/New_York "$tm" America/Los_Angeles)]"
  echo "   arg    -> [$(tz_calc America/Argentina/Buenos_Aires "$tm" America/Los_Angeles)]"
  echo
  echo "** NYC"
  echo "   london -> [$(tz_calc Europe/London "$tm" America/New_York)]"
  echo "   sf     -> [$(tz_calc America/Los_Angeles "$tm" America/New_York)]"
  echo "   arg    -> [$(tz_calc America/Argentina/Buenos_Aires "$tm" America/New_York)]"
}
