#!/usr/bin/env bash
# Self-contained test suite for trush. No bats (or other test framework) needed.
set -u

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
TRUSH="$SCRIPT_DIR/../trush"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/trush-tests.XXXXXX") || {
  printf 'could not create a temporary directory\n' >&2
  exit 1
}
trap 'rm -rf -- "$TMP"' EXIT

ACT_OUT="$TMP/actual.out"
ACT_ERR="$TMP/actual.err"
EXP_OUT="$TMP/expected.out"
EXP_ERR="$TMP/expected.err"

TEST_NUM=0
FAILED=0
TEST_FAILED=0
RC=0

run_trush() {
  "$TRUSH" "$@" >"$ACT_OUT" 2>"$ACT_ERR"
  RC=$?
}

run_trush_path() {
  local fake_bin=$1
  shift
  PATH="$fake_bin:$PATH" "$TRUSH" "$@" >"$ACT_OUT" 2>"$ACT_ERR"
  RC=$?
}

run_trush_stdin() {
  local input=$1
  shift
  printf '%s' "$input" | "$TRUSH" "$@" >"$ACT_OUT" 2>"$ACT_ERR"
  RC=$?
}

run_trush_in_dir() {
  local dir=$1
  shift
  ( cd -- "$dir" && "$TRUSH" "$@" ) >"$ACT_OUT" 2>"$ACT_ERR"
  RC=$?
}

note() {
  printf '# %s\n' "$*"
}

fail() {
  note "$*"
  TEST_FAILED=1
}

assert_rc() {
  if [[ $RC != "$1" ]]; then
    fail "exit code: expected $1, got $RC"
  fi
}

assert_no_out() {
  if [[ -s $ACT_OUT ]]; then
    fail "stdout was expected to be empty"
    sed 's/^/# actual stdout: /' "$ACT_OUT"
  fi
}

assert_no_err() {
  if [[ -s $ACT_ERR ]]; then
    fail "stderr was expected to be empty"
    sed 's/^/# actual stderr: /' "$ACT_ERR"
  fi
}

assert_out() {
  cat >"$EXP_OUT"
  if ! diff -u --label expected --label actual "$EXP_OUT" "$ACT_OUT"; then
    fail "stdout mismatch"
  fi
}

assert_err() {
  cat >"$EXP_ERR"
  if ! diff -u --label expected --label actual "$EXP_ERR" "$ACT_ERR"; then
    fail "stderr mismatch"
  fi
}

run_test() {
  local label=$1
  local fn=$2
  TEST_NUM=$((TEST_NUM + 1))
  TEST_FAILED=0
  "$fn"
  if (( TEST_FAILED )); then
    printf 'not ok %d - %s\n' "$TEST_NUM" "$label"
    FAILED=$((FAILED + 1))
  else
    printf 'ok %d - %s\n' "$TEST_NUM" "$label"
  fi
}

# ---- tests -----------------------------------------------------------------

test_not_found() {
  run_trush -c 'lss'
  assert_rc 127
  assert_no_out
  assert_err <<'EOF'
bash: lss: command not found

Who is lss? Nobody knows lss. Very sad.
We have the best commands—tremendous commands—ls is a great command.
But lss? Never heard of it. Fake command. Believe me.
EOF
}

test_permission_exec() {
  mkdir -p "$TMP/sandbox"
  : >"$TMP/sandbox/deploy.sh"
  chmod 644 "$TMP/sandbox/deploy.sh"

  run_trush_in_dir "$TMP/sandbox" ./deploy.sh
  assert_rc 126
  assert_no_out
  assert_err <<'EOF'
bash: ./deploy.sh: Permission denied

Permission denied? Total disaster. Very unfair.
The fake news shell says no. We have the best permissions,
tremendous permissions, but this one is very dishonest.
We’re going to chmod +x, and we’re going to win.
EOF
}

test_permission_read() {
  local fake_bin="$TMP/fake-cat-bin"
  mkdir -p "$fake_bin"
  cat >"$fake_bin/cat" <<'EOF'
#!/usr/bin/env bash
printf 'cat: /etc/shadow: Permission denied\n' >&2
exit 1
EOF
  chmod +x "$fake_bin/cat"

  run_trush_path "$fake_bin" -c 'cat /etc/shadow'
  assert_rc 1
  assert_no_out
  assert_err <<'EOF'
cat: /etc/shadow: Permission denied

Nobody has ever seen permissions like this. Sad!
They don’t want you to see it. Very dishonest.
But we’re going to fix it, and it’s going to be beautiful.
EOF
}

test_cd_missing() {
  local missing="$TMP/no-such-dir"

  run_trush cd "$missing"
  assert_rc 1
  assert_no_out
  assert_err <<EOF
bash: cd: $missing: No such file or directory

No such directory. A disaster.
Nobody knows no-such-dir. We have the best directories,
tremendous directories, but this one doesn’t exist.
We’re going to make this directory great again.
EOF
}

test_unclosed_quote() {
  run_trush -c 'echo "hello'
  assert_rc 2
  assert_no_out
  assert_err <<'EOF'
bash: unexpected EOF while looking for matching `"'

Unclosed quote. Total disaster.
Very dishonest quote. Nobody closes quotes like this.
We will close it, folks, and we’ll win so much
you’ll get tired of winning.
EOF
}

test_disk_full() {
  local fake_bin="$TMP/fake-df-bin"
  mkdir -p "$fake_bin"
  cat >"$fake_bin/df" <<'EOF'
#!/usr/bin/env bash
printf '/dev/sda1  100%%\n'
EOF
  chmod +x "$fake_bin/df"

  run_trush_path "$fake_bin" -c 'df -h'
  assert_rc 0
  assert_out <<'EOF'
/dev/sda1  100%
EOF
  assert_err <<'EOF'

Disk full. A disaster. The fake news media says storage.
We’re going to build a bigger disk—tremendous disk—
and make the files pay for it.
EOF
}

test_success() {
  run_trush -c 'echo hello'
  assert_rc 0
  assert_out <<'EOF'
hello
EOF
  assert_no_err
}

test_success_with_stderr_warning() {
  run_trush -c 'echo warning >&2'
  assert_rc 0
  assert_no_out
  assert_err <<'EOF'
warning
EOF
}

test_generic_failure() {
  run_trush -c 'false'
  assert_rc 1
  assert_no_out
  assert_err <<'EOF'

Exit code 1. Total disaster. Very unfair.
We have the best commands—tremendous commands—but this one is very dishonest.
We’re going to fix it, and it’s going to be beautiful.
EOF
}

test_exit_status() {
  run_trush -c 'exit 7'
  assert_rc 7
  assert_no_out
  assert_no_err
}

test_argv_quoting() {
  run_trush printf '%s\n' 'hello world' '*'
  assert_rc 0
  assert_out <<'EOF'
hello world
*
EOF
  assert_no_err
}

test_c_positional_args() {
  run_trush -c 'printf "[%s][%s][%s]\n" "$0" "$1" "$2"' NAME ONE TWO
  assert_rc 0
  assert_out <<'EOF'
[NAME][ONE][TWO]
EOF
  assert_no_err
}

test_batch_state_persists() {
  local input
  printf -v input 'cd %q\npwd\n' "$TMP"

  run_trush_stdin "$input"
  assert_rc 0
  assert_out <<EOF
$TMP
EOF
  assert_no_err
}

test_batch_previous_status() {
  run_trush_stdin $'false\necho status=$?\n'
  assert_rc 0
  assert_out <<'EOF'
status=1
EOF
  assert_err <<'EOF'

Exit code 1. Total disaster. Very unfair.
We have the best commands—tremendous commands—but this one is very dishonest.
We’re going to fix it, and it’s going to be beautiful.
EOF
}

test_quoted_ampersand_still_roasts() {
  run_trush -c 'echo "a & b"; lss'
  assert_rc 127
  assert_out <<'EOF'
a & b
EOF
  assert_err <<'EOF'
bash: lss: command not found

Who is lss? Nobody knows lss. Very sad.
We have the best commands—tremendous commands—ls is a great command.
But lss? Never heard of it. Fake command. Believe me.
EOF
}

test_missing_file() {
  local missing="$TMP/missing.txt"

  run_trush cat "$missing"
  assert_rc 1
  assert_no_out
  assert_err <<EOF
cat: $missing: No such file or directory

No such file. A disaster.
Nobody knows missing.txt. We have the best files—tremendous files—
but this one doesn’t exist. Very dishonest.
We’re going to make this file great again.
EOF
}

# ---- runner ----------------------------------------------------------------

run_test 'command not found is roasted' test_not_found
run_test 'permission denied when executing a script' test_permission_exec
run_test 'permission denied when reading a file' test_permission_read
run_test 'cd to a missing directory' test_cd_missing
run_test 'unclosed quote' test_unclosed_quote
run_test 'df at 100%' test_disk_full
run_test 'successful command is untouched' test_success
run_test 'stderr warning on success is shown, not roasted' test_success_with_stderr_warning
run_test 'generic failure' test_generic_failure
run_test 'exit status is preserved' test_exit_status
run_test 'argv mode quotes arguments safely' test_argv_quoting
run_test '-c positional parameters' test_c_positional_args
run_test 'batch mode keeps shell state' test_batch_state_persists
run_test 'batch mode preserves the previous status' test_batch_previous_status
run_test 'quoted ampersand does not hide a roast' test_quoted_ampersand_still_roasts
run_test 'missing file' test_missing_file

printf '%d tests, %d failed\n' "$TEST_NUM" "$FAILED"
(( FAILED == 0 ))
