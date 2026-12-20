#!/bin/sh
# Run pandoc with citeproc and ookcite.lua on sample.md and check the markers.
# Usage: sh test/pandoc/run.sh   (pandoc 3.x on PATH; writes nothing)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
fail=0

run() {
  pandoc -f markdown -t html --citeproc "$@" \
    --lua-filter="$root/pandoc/ookcite.lua" \
    --bibliography="$here/sample.bib" "$here/sample.md"
}

check() {
  label=$1
  pattern=$2
  if printf '%s\n' "$out" | grep -q -E "$pattern"; then
    echo "ok   $label"
  else
    echo "FAIL $label"
    fail=1
  fi
}

# 1. link-citations on: citeproc links the cites, the filter must not nest links.
out=$(run -M link-citations=true)
check "cite linked to goswami2026" 'href="#ref-goswami2026"'
check "entry id" 'id="ref-goswami2026"'
if printf '%s\n' "$out" | grep -q -E '<a [^>]*>[^<]*<a '; then
  echo "FAIL nested links"; fail=1
else
  echo "ok   no nested links"
fi

# 2. link-citations off: the filter links a single-key cite.
# Pandoc 3's HTML writer splits the tag and adds role="doc-biblioref",
# so the href is not the single-line <a href="#ref-KEY"> the writer used to print.
out=$(run -M link-citations=false)
check "single cite linked by the filter" 'href="#ref-goswami2026"'

# 3. A style that prints no DOI: the filter adds one for the two entries that
#    have a DOI in sample.bib, and none for the book.
out=$(run -M link-citations=true --csl="$here/no-doi.csl")
check "DOI link for goswami2026" 'href="https://doi.org/10.1016/j.mex.2026.103851"'
check "DOI link for henkelman2000" 'href="https://doi.org/10.1063/1.1329672"'
count=$(printf '%s\n' "$out" | grep -o 'href="https://doi.org/' | wc -l)
if [ "$count" -eq 2 ]; then
  echo "ok   exactly two DOI links"
else
  echo "FAIL expected 2 DOI links, got $count"; fail=1
fi

exit $fail
