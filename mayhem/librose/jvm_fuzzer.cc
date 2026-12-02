// rose-jvm: JVM class files and jar archives through EngineJvm::parseContainers (ModulesJvm, SgAsmJvm*
// class-file parsing, the jar/zip reader). Byte 0 selects .class (even) or .jar (odd).
#include "common.h"
#include <Rose/BinaryAnalysis/Partitioner2/EngineJvm.h>

using namespace Rose::BinaryAnalysis::Partitioner2;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    if (size < 1) return 0;
    roseFuzzInit();
    std::string path = roseFuzzWriteFile(data + 1, size - 1, (data[0] & 1) ? ".jar" : ".class");
    try {
        EngineJvm::Ptr engine = EngineJvm::instance();
        engine->settings().engine.exitOnError = false;   // throw instead of exit(1) on a bad container
        engine->parseContainers(std::vector<std::string>{path});
    } catch (const std::exception &) {
    }
    unlink(path.c_str());
    return 0;
}
