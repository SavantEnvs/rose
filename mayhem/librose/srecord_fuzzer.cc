// rose-srecord: Motorola S-Record / Intel HEX text through SRecord::parse, then loading the records into a
// memory map (SRecord::load), the path ROSE's tools take for srec/ihex specimens.
#include "common.h"
#include <Rose/BinaryAnalysis/MemoryMap.h>
#include <Rose/BinaryAnalysis/SRecord.h>
#include <sstream>

using namespace Rose::BinaryAnalysis;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    roseFuzzInit();
    std::istringstream in(std::string(reinterpret_cast<const char *>(data), size));
    try {
        std::vector<SRecord> records = SRecord::parse(in);
        MemoryMap::Ptr map = MemoryMap::instance();
        SRecord::load(records, map);
    } catch (const std::exception &) {
    }
    return 0;
}
