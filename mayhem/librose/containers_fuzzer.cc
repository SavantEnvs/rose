// rose-containers: ELF / PE / other executable containers through the binary engine's container parser
// (EngineBinary::parseContainers -> SgAsmGenericFile / SgAsmElf* / SgAsmPE* header and section parsing).
#include "common.h"
#include <Rose/BinaryAnalysis/Partitioner2/EngineBinary.h>

using namespace Rose::BinaryAnalysis::Partitioner2;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    roseFuzzInit();
    std::string path = roseFuzzWriteFile(data, size, ".bin");
    try {
        EngineBinary::Ptr engine = EngineBinary::instance();
        engine->settings().engine.exitOnError = false;   // throw instead of exit(1) on a bad container
        engine->parseContainers(std::vector<std::string>{path});
    } catch (const std::exception &) {
    }
    unlink(path.c_str());
    return 0;
}
