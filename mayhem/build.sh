#!/usr/bin/env bash
#
# mayhem/build.sh — build ROSE's YAML/JSON configuration reader with sanitizers, the libFuzzer harness
# and its standalone reproducer, and the known-answer driver used by mayhem/test.sh.
#
# Upstream's own CMake configures the tree (binary analysis only) and builds the `util_sawyer` object
# library (src/Sawyer: Yaml, CommandLine, Message, ...). src/Rose/Yaml.C is the ::Rose wrapper the
# binary-analysis tools call; it depends only on Sawyer and the bundled nlohmann::json, so it is compiled
# here next to the harness instead of through the full librose (whose ROSETTA-generated AST makes the
# complete library far too large to rebuild inside the gate and grading time limits).
set -euo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
export SANITIZER_FLAGS DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS

cd "$SRC"

CMAKE_COMMON=(-S . -DENABLE_BINARY_ANALYSIS=ON -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Debug
  -DZ3_ROOT=no -DCAPSTONE_ROOT=no -DGCRYPT_ROOT=no -DMAGIC_ROOT=no -DSQLITE3_ROOT=no
  -DDWARF_ROOT=no -DELF_ROOT=no -Wno-dev)

# Include paths / defines the util_sawyer objects are compiled with (from upstream's CMake).
inc() { echo "-I$1 -I$SRC -I$SRC/src -I$SRC/src/util -I$SRC/src/3rdPartyLibraries/json -DBOOST_BIND_GLOBAL_PLACEHOLDERS -DCOMPILING_ROSE -std=c++14 -pthread"; }
BOOST_LIBS="-lboost_filesystem -lboost_thread -lboost_chrono -lboost_regex -lboost_system -lboost_iostreams -ldl -pthread"

# 1) Sanitized library build (the fuzzed code).
# SanCov on the library and the harness, unconditionally (also with an empty SANITIZER_FLAGS).
FUZZ_FLAGS="$SANITIZER_FLAGS -fsanitize=fuzzer-no-link $DEBUG_FLAGS -O1"
cmake -B mayhem/build-fuzz "${CMAKE_COMMON[@]}" \
  -DCMAKE_C_FLAGS="$FUZZ_FLAGS" -DCMAKE_CXX_FLAGS="$FUZZ_FLAGS" \
  -DCMAKE_C_FLAGS_DEBUG="" -DCMAKE_CXX_FLAGS_DEBUG=""
cmake --build mayhem/build-fuzz --target util_sawyer -j"$MAYHEM_JOBS"
FUZZ_OBJS=(mayhem/build-fuzz/src/Sawyer/CMakeFiles/util_sawyer.dir/*.o)

# 2) Harness: fuzzer + standalone reproducer.
I="$(inc mayhem/build-fuzz)"
$CXX $FUZZ_FLAGS $I -c src/Rose/Yaml.C -o mayhem/build-fuzz/RoseYaml.o
$CXX $FUZZ_FLAGS $I -c mayhem/rose_yaml_fuzzer.cc -o mayhem/build-fuzz/rose_yaml_fuzzer.o
$CXX $FUZZ_FLAGS -c mayhem/lsan_off.cc -o mayhem/build-fuzz/lsan_off.o
$CC $FUZZ_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o mayhem/build-fuzz/standalone_main.o
LINK=(mayhem/build-fuzz/rose_yaml_fuzzer.o mayhem/build-fuzz/RoseYaml.o mayhem/build-fuzz/lsan_off.o "${FUZZ_OBJS[@]}")
$CXX $FUZZ_FLAGS $LIB_FUZZING_ENGINE "${LINK[@]}" $BOOST_LIBS -o "$SRC/rose-yaml-fuzzer"
$CXX $FUZZ_FLAGS mayhem/build-fuzz/standalone_main.o "${LINK[@]}" $BOOST_LIBS -o "$SRC/rose-yaml-fuzzer-standalone"

# 3) Known-answer driver for test.sh, from a separate tree with the project's normal flags.
cmake -B mayhem/build-test "${CMAKE_COMMON[@]}" \
  -DCMAKE_C_FLAGS="$COVERAGE_FLAGS" -DCMAKE_CXX_FLAGS="$COVERAGE_FLAGS" \
  -DCMAKE_C_FLAGS_DEBUG="-O1" -DCMAKE_CXX_FLAGS_DEBUG="-O1"
cmake --build mayhem/build-test --target util_sawyer -j"$MAYHEM_JOBS"
I="$(inc mayhem/build-test)"
$CXX -O1 $COVERAGE_FLAGS $I src/Rose/Yaml.C mayhem/yaml_check.cc \
  mayhem/build-test/src/Sawyer/CMakeFiles/util_sawyer.dir/*.o $BOOST_LIBS \
  -o mayhem/build-test/yaml_check
