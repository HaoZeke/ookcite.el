#!/bin/sh
# Run pandoc with citeproc and ookcite.lua over the fixtures and check the markers.
# Usage: sh test/pandoc/run.sh   (pandoc 3.x on PATH)
# Stderr of the mixed runs is kept under a temp directory. Nothing is deleted.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
tmp=$(mktemp -d)
fail=0

run() {
  pandoc -f markdown -t html --citeproc "$@" \
    --lua-filter="$root/pandoc/ookcite.lua" \
    --bibliography="$here/sample.bib" "$here/sample.md"
}

# plain FILE [pandoc options]: citeproc without the filter.
plain() {
  file=$1
  shift
  pandoc -f markdown -t html --citeproc "$@" \
    --bibliography="$here/sample.bib" "$here/$file"
}

filtered() {
  file=$1
  shift
  pandoc -f markdown -t html --citeproc "$@" \
    --lua-filter="$root/pandoc/ookcite.lua" \
    --bibliography="$here/sample.bib" "$here/$file"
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

# Pandoc 3's HTML writer splits tags across lines. Match the attributes
# after the newlines have been turned into spaces.
check_flat() {
  label=$1
  pattern=$2
  if printf '%s\n' "$out" | tr '\n' ' ' | grep -q -E "$pattern"; then
    echo "ok   $label"
  else
    echo "FAIL $label"
    fail=1
  fi
}

# ids: the entry ids in the output held in $out, in order, on one line.
ids() {
  printf '%s\n' "$out" | grep -o 'id="ref-[A-Za-z0-9]*"' | sed 's/id="//; s/"//' | tr '\n' ' '
}

expect() {
  label=$1
  got=$2
  want=$3
  if [ "$got" = "$want" ]; then
    echo "ok   $label"
  else
    echo "FAIL $label: got '$got', want '$want'"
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

# 4. A pure [@key] post: one refs div, the order citeproc wrote, no warning.
out=$(filtered sample.md 2>"$tmp/err")
expect "pure Pandoc post: one refs div" "$(printf '%s\n' "$out" | grep -c 'id="refs"')" 1
expect "pure Pandoc post: entry order is citeproc's" "$(ids)" \
  "$(out=$(plain sample.md); ids)"
expect "pure Pandoc post: no warning" "$(cat "$tmp/err")" ""

# 5. A pure [cite:@key] post, as the org-cite processor wrote it: the filter changes nothing.
out=$(filtered org.md 2>"$tmp/err")
plain_out=$(plain org.md)
expect "pure org-cite post: output is unchanged" "$out" "$plain_out"
check_flat "pure org-cite post: org-cite span kept" 'class="citation"[[:space:]]+data-cites="goswami2026"'
expect "pure org-cite post: entries" "$(ids)" "ref-goswami2026 ref-henkelman2000 "

# 6. A post that cites both ways. oc-ookcite.el hands its [cite:@key] citations
#    to Pandoc as [@key], so mixed.md is plain Pandoc Markdown: one citeproc run,
#    one list, each key once, in citeproc's order.
out=$(filtered mixed.md -M link-citations=false 2>"$tmp/err")
expect "mixed post: one refs div" "$(printf '%s\n' "$out" | grep -c 'id="refs"')" 1
expect "mixed post: each entry once, in citeproc order" "$(ids)" \
  "ref-nodoi2020 ref-goswami2026 ref-henkelman2000 "
check "mixed post: prefix and locator kept" 'see Goswami 2026, (p\. )?3'
check_flat "mixed post: noauthor form prints the year only" 'data-cites="henkelman2000">(<a [^>]*>)?\(2000\)'
check_flat "mixed post: in-text cite linked by the filter" 'href="#ref-goswami2026"'
expect "mixed post: no warning" "$(cat "$tmp/err")" ""

# 7. The same with a numeric style: numbers [1] to [3] once each, in order of first
#    appearance, with no repeated number (one citeproc run numbers every citation).
out=$(filtered mixed-numeric.md -M link-citations=false --csl="$here/numeric.csl" 2>"$tmp/err")
expect "mixed numeric post: entries in order of first citation" "$(ids)" \
  "ref-nodoi2020 ref-henkelman2000 ref-goswami2026 "
for n in 1 2 3; do
  check_flat "mixed numeric post: entry [$n]" "csl-left-margin\">\\[$n\\]"
done
expect "mixed numeric post: three entries" \
  "$(printf '%s\n' "$out" | grep -c 'csl-left-margin')" 3
check_flat "mixed numeric post: first cite is [1]" 'href="#ref-nodoi2020"[^>]*>\[1\]'
check "mixed numeric post: pair is [2, 3]" '\[2, 3\]'
check_flat "mixed numeric post: repeated cite is [3]" 'href="#ref-goswami2026"[^>]*>\[3\]'
if printf '%s\n' "$out" | grep -q '\[4\]'; then
  echo "FAIL mixed numeric post: a fourth number"; fail=1
else
  echo "ok   mixed numeric post: no fourth number"
fi
expect "mixed numeric post: no warning" "$(cat "$tmp/err")" ""

# 8. Fallback: entries that were rendered before Pandoc ran (fallback.md has an
#    org-cite list and Pandoc cites). One list, each key once, org-cite entries first.
out=$(filtered fallback.md 2>"$tmp/err")
expect "fallback: one refs div" "$(printf '%s\n' "$out" | grep -c 'id="refs"')" 1
expect "fallback: one heading" "$(printf '%s\n' "$out" | grep -c '<h2[^>]*>References')" 1
expect "fallback: each entry once, org-cite entries first" "$(ids)" \
  "ref-goswami2026 ref-henkelman2000 ref-nodoi2020 "
check_flat "fallback: org-cite span kept" 'class="citation"[[:space:]]+data-cites="goswami2026"'
out=$(plain fallback.md)
expect "fallback without the filter: goswami2026 twice" \
  "$(printf '%s\n' "$out" | grep -c 'id="ref-goswami2026"')" 2

exit $fail
