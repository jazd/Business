#!/usr/bin/env bash
# Today's site, content, and assembly helpers keep working when a shop
# individual is not supplied. A later nullable column, when present, stays null.
# IndividualContent, when present, stays empty.
#
#   ./scripts/test-tenant-fields-idle.sh [business.sqlite3]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
SRC="${1:-$ROOT/business.sqlite3}"

if [[ ! -f "$SRC" ]]; then
  echo "Error: SQLite template not found: $SRC" >&2
  exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
DB="$TMP/business.sqlite3"
cp -a "$SRC" "$DB"
sqlite3 "$DB" < "$ROOT/SQLite/0.2.16-0.2.17.sql"
export SQLITE_DB="$DB"

fail() {
  echo "Error: $*" >&2
  exit 1
}

has_column() {
  local table="$1"
  local column="$2"
  local n
  n=$(sqlite3 "$DB" "SELECT COUNT(*) FROM pragma_table_info('$table') WHERE name = '$column';")
  [[ "$n" == "1" ]]
}

has_table() {
  local n
  n=$(sqlite3 "$DB" "SELECT COUNT(*) FROM sqlite_master WHERE type = 'table' AND name = '$1';")
  [[ "$n" == "1" ]]
}

PUT="$ROOT/Bash/sqlite/PutAssemblyPart"
REMOVE="$ROOT/Bash/sqlite/RemoveAssemblyPart"
PART="$ROOT/Bash/sqlite/GetPart"
CONTENT="$ROOT/Bash/sqlite/SetContent"
SITE_LINK="$ROOT/Bash/sqlite/SetContentSite"
SENTENCE="$ROOT/Bash/sqlite/GetSentence"

asm=$("$PART" "Idle Assembly" "IdleVer")
child=$("$PART" "Idle Child" "IdleVer")
[[ -n "$asm" && -n "$child" && "$asm" != "$child" ]] || fail "parts are $asm and $child"

"$PUT" "$asm" "$child" U1 1
open_count=$(sqlite3 "$DB" "SELECT COUNT(*) FROM AssemblyPart WHERE assembly = $asm AND stop IS NULL;")
[[ "$open_count" == "1" ]] || fail "open assembly lines are $open_count"
listed=$(sqlite3 "$DB" "SELECT COUNT(*) FROM Assemblies WHERE assembly = $asm;")
[[ "$listed" == "1" ]] || fail "Assemblies lists $listed rows for $asm"

"$PUT" "$asm" "$child" U1 1
open_count=$(sqlite3 "$DB" "SELECT COUNT(*) FROM AssemblyPart WHERE assembly = $asm AND stop IS NULL;")
[[ "$open_count" == "1" ]] || fail "second PutAssemblyPart left $open_count open rows"

if has_column AssemblyPart individual; then
  ind=$(sqlite3 "$DB" "SELECT individual FROM AssemblyPart WHERE assembly = $asm AND stop IS NULL;")
  [[ -z "$ind" ]] || fail "AssemblyPart.individual is '$ind'"
fi

"$REMOVE" "$asm"
open_count=$(sqlite3 "$DB" "SELECT COUNT(*) FROM AssemblyPart WHERE assembly = $asm AND stop IS NULL;")
[[ "$open_count" == "0" ]] || fail "RemoveAssemblyPart left $open_count open rows"
listed=$(sqlite3 "$DB" "SELECT COUNT(*) FROM Assemblies WHERE assembly = $asm;")
[[ "$listed" == "0" ]] || fail "stopped assembly $asm still in Assemblies"

body=$("$CONTENT" "Idle body")
body_again=$("$CONTENT" "Idle body")
[[ -n "$body" && "$body" == "$body_again" ]] || fail "SetContent returned $body then $body_again"

name_id=$("$SENTENCE" "Idle Site")
sqlite3 "$DB" "INSERT INTO Site (name) VALUES ($name_id);"
site=$(sqlite3 "$DB" "SELECT id FROM Site WHERE name = $name_id ORDER BY id DESC LIMIT 1;")
[[ -n "$site" ]] || fail "site was not created"
if has_column Site owner; then
  owner=$(sqlite3 "$DB" "SELECT owner FROM Site WHERE id = $site;")
  [[ -z "$owner" ]] || fail "Site.owner is '$owner'"
fi

"$SITE_LINK" "$site" "$body" >/dev/null
"$SITE_LINK" "$site" "$body" >/dev/null
links=$(sqlite3 "$DB" "SELECT COUNT(*) FROM ContentSite WHERE site = $site AND content = $body AND stop IS NULL;")
[[ "$links" == "1" ]] || fail "open ContentSite rows are $links"

if has_table IndividualContent; then
  n=$(sqlite3 "$DB" "SELECT COUNT(*) FROM IndividualContent;")
  [[ "$n" == "0" ]] || fail "IndividualContent has $n rows"
fi

BOOK="$ROOT/Bash/sqlite/GetBook"
pay=$(sqlite3 "$DB" "SELECT s.value FROM JournalName j JOIN Sentence s ON s.id = j.name AND s.culture = 1033 WHERE j.journal = 6;")
book=$("$BOOK" "Idle Book" "$pay" Cash Supply)
book_again=$("$BOOK" "Idle Book" "$pay" Cash Supply)
[[ -n "$book" && "$book" == "$book_again" ]] || fail "GetBook returned $book then $book_again"
if has_column BookName individual; then
  bind=$(sqlite3 "$DB" "SELECT individual FROM BookName WHERE book = $book;")
  [[ -z "$bind" ]] || fail "BookName.individual is '$bind'"
fi

list_id=$("$ROOT/Bash/sqlite/GetWord" "IdleList")
camp_name=$("$SENTENCE" "Idle Campaign")
sqlite3 "$DB" "INSERT INTO Campaign (name, listName) VALUES ($camp_name, $list_id);"
camp=$(sqlite3 "$DB" "SELECT id FROM Campaign WHERE name = $camp_name ORDER BY id DESC LIMIT 1;")
"$ROOT/Bash/sqlite/StartCampaign" "$camp" >/dev/null
"$ROOT/Bash/sqlite/StartCampaign" "$camp" >/dev/null
runs=$(sqlite3 "$DB" "SELECT COUNT(*) FROM CampaignRun WHERE campaign = $camp AND stop IS NULL;")
[[ "$runs" == "1" ]] || fail "open campaign runs are $runs"
if has_column CampaignRun individual; then
  rind=$(sqlite3 "$DB" "SELECT individual FROM CampaignRun WHERE campaign = $camp AND stop IS NULL;")
  [[ -z "$rind" ]] || fail "CampaignRun.individual is '$rind'"
fi
if has_table IndividualCampaign; then
  n=$(sqlite3 "$DB" "SELECT COUNT(*) FROM IndividualCampaign;")
  [[ "$n" == "0" ]] || fail "IndividualCampaign has $n rows"
fi

desc=$("$SENTENCE" "Idle description")
sqlite3 "$DB" "INSERT INTO PartDescription (part, description) VALUES ($child, $desc);"
if has_column PartDescription individual; then
  dind=$(sqlite3 "$DB" "SELECT individual FROM PartDescription WHERE part = $child AND description = $desc;")
  [[ -z "$dind" ]] || fail "PartDescription.individual is '$dind'"
fi
sqlite3 "$DB" "INSERT INTO Path (protocol, secure, value) VALUES ('http', 0, '/idle');"
path_id=$(sqlite3 "$DB" "SELECT id FROM Path WHERE value = '/idle' ORDER BY id DESC LIMIT 1;")
type_id=$("$ROOT/Bash/sqlite/GetWord" "datasheet")
sqlite3 "$DB" "INSERT INTO PartPath (part, type, path) VALUES ($child, $type_id, $path_id);"
if has_column PartPath individual; then
  pind=$(sqlite3 "$DB" "SELECT individual FROM PartPath WHERE part = $child AND path = $path_id;")
  [[ -z "$pind" ]] || fail "PartPath.individual is '$pind'"
fi

fmt=$("$ROOT/Bash/sqlite/SetFormat" "Idle format")
fmt_again=$("$ROOT/Bash/sqlite/SetFormat" "Idle format")
[[ -n "$fmt" && "$fmt" == "$fmt_again" ]] || fail "SetFormat returned $fmt then $fmt_again"
if has_table IndividualFormat; then
  n=$(sqlite3 "$DB" "SELECT COUNT(*) FROM IndividualFormat;")
  [[ "$n" == "0" ]] || fail "IndividualFormat has $n rows"
fi

echo "tenant fields idle ($SRC)"
