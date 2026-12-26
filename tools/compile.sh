#!/bin/sh
# compile.sh: compiles a copy of the project in docker (Quartus 17.0.2) -> build/Z88_YYYYMMDD.rbf (another date: compile.sh YYYYMMDD; never overwrite a released file)
P="$(cd "$(dirname "$0")/.." && pwd)"; B="$HOME/.cache/z88-build"; mkdir -p "$P/build" "$B"
# one compilation at a time: two in the same folder spoil each other's .qsf
N=z88-compile; [ -n "$(docker ps -q -f name=^$N\$)" ] && { echo "A compilation is already running (docker stop $N to stop it)"; exit 2; }
trap 'docker stop -t 3 $N >/dev/null 2>&1' INT TERM
rsync -a --delete --exclude db --exclude incremental_db --exclude output_files --exclude build_id.v "$P/sys" "$P/rtl" "$P"/Z88.* "$P/files.qip" "$B/" || exit 1
docker run --rm --name $N -u $(id -u):$(id -g) -e HOME=/tmp -v "$B":/w -w /w theypsilon/quartus-lite-c5:17.0.2 quartus_sh --flow compile Z88 > "$P/build/compile.log" 2>&1; W=$?
[ $W = 0 ] && cp "$B/output_files/Z88.rbf" "$P/build/Z88_${1:-$(date +%Y%m%d)}.rbf" && ls -la "$P"/build/*.rbf
grep -a -E "^Error|Timing requirements not met|Info: Elapsed time" "$P/build/compile.log" | tail -12; cat "$B"/output_files/*.fit.summary 2>/dev/null | grep -E "Logic utilization|block memory bits"
exit $W
