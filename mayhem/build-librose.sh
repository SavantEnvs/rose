#!/usr/bin/env bash
# mayhem/build-librose.sh — the sanitized librose (binary analysis only) the librose harnesses link against.
# Called by mayhem/build.sh with FUZZ_FLAGS and CMAKE_COMMON exported. Approved exceptions:
#  - -fno-sanitize=vptr on librose only: ROSE's AST memory-pool allocator writes p_freepointer into
#    unconstructed Sg* slots, which UBSan's vptr check aborts on for every input.
#  - ASAN_OPTIONS=detect_leaks=0 for this build step only: the sanitized ROSETTA generator
#    (CxxGrammarMetaProgram) leaks and LSan would fail the AST source generation.
# The ROSETTA generator is a build tool, not fuzzed code: its own objects are compiled -O2 without sanitizers
# (sed on the generated flags.make; the link keeps the sanitizer runtime the util objects need), so the AST sources (re)generated on every clean rebuild come from a fast,
# uninstrumented generator (about 96 s under ASan otherwise). Its output does not depend on the flags.
# lld links the 2.4 GB librose.so in a fraction of the time GNU ld takes.
set -euo pipefail
cd "$SRC"
t0=$(date +%s)
ROSE_FLAGS="$FUZZ_FLAGS -fno-sanitize=vptr"
cmake -B mayhem/build-rose $CMAKE_COMMON \
  -DCMAKE_C_FLAGS="$ROSE_FLAGS" -DCMAKE_CXX_FLAGS="$ROSE_FLAGS" \
  -DCMAKE_C_FLAGS_DEBUG="" -DCMAKE_CXX_FLAGS_DEBUG="" \
  -DCMAKE_SHARED_LINKER_FLAGS="-fuse-ld=lld" -DCMAKE_EXE_LINKER_FLAGS="-fuse-ld=lld"
G=mayhem/build-rose/src/ROSETTA/src/CMakeFiles/CxxGrammarMetaProgram.dir
sed -i -E '/^CXX_FLAGS/{s/ -f(no-)?sanitize[^ ]*//g;s/ -O0/ -O2/g}' "$G/flags.make"
echo "TIMING configure $(( $(date +%s) - t0 ))s"
ASAN_OPTIONS="${ASAN_OPTIONS:+$ASAN_OPTIONS:}detect_leaks=0" \
  cmake --build mayhem/build-rose --target CxxGrammarMetaProgram -j"$MAYHEM_JOBS"
echo "TIMING generator built $(( $(date +%s) - t0 ))s"
ASAN_OPTIONS="${ASAN_OPTIONS:+$ASAN_OPTIONS:}detect_leaks=0" \
  cmake --build mayhem/build-rose --target ROSE_DLL -j"$MAYHEM_JOBS"
echo "TIMING librose total $(( $(date +%s) - t0 ))s"
