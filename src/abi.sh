#!/bin/bash
# Check library compatibility with base glibc
. "$(dirname "$0")/lib.sh"

require ldd find

IFS=: read -ra dirs <<< "${LD_LIBRARY_PATH:-}"
[ "${#dirs[@]}" -gt 0 ] || { skip "abi (LD_LIBRARY_PATH empty)"; exit 0; }

[ -n "$(find "${dirs[@]}" -type f -name '*.so*' -print -quit 2>/dev/null)" ] \
  || { fail "no libraries found in LD_LIBRARY_PATH"; exit 1; }

bad=0
while read -r lib; do
  if errs=$(ldd "$lib" 2>&1 | grep "version .* not found"); then
    echo "$errs"; bad=$((bad + 1))
  fi
done < <(find "${dirs[@]}" -type f -name '*.so*' 2>/dev/null)
check "libraries match base ABI ($bad bad)" test "$bad" -eq 0

exit "$FAILED"
