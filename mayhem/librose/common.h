// Shared helpers for the librose harnesses: one-time ROSE initialization, and writing the input to a
// file with a given extension (ROSE's container parsers read files by name).
#pragma once
#include <rose.h>
#include <Rose/Initialize.h>
#include <Rose/Diagnostics.h>
#include <Sawyer/Assert.h>
#include <cstdint>
#include <cstdio>
#include <string>
#include <unistd.h>

static void roseFuzzInit() {
    static bool done = false;
    if (!done) {
        ROSE_INITIALIZE;
        // Diagnostics to stderr would dominate the run time; errors still surface as exceptions/aborts.
        Rose::Diagnostics::mfacilities.control("none");
        // Upstream's CMake configures failed assertions to exit(1) (ROSE_ASSERTION_EXIT); a failed
        // assertion is a crash, so fall back to Sawyer's default abort() with its stack trace.
        Sawyer::Assert::assertFailureHandler = nullptr;
        done = true;
    }
}

static std::string roseFuzzWriteFile(const uint8_t *data, size_t size, const char *ext) {
    std::string path = "/tmp/rose-fuzz-" + std::to_string(getpid()) + ext;
    if (FILE *f = fopen(path.c_str(), "wb")) {
        if (size) fwrite(data, 1, size, f);
        fclose(f);
    }
    return path;
}
