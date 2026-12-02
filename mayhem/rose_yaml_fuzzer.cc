// libFuzzer harness for ROSE's YAML/JSON configuration reader (src/Rose/Yaml.C -> Sawyer::Yaml in
// src/Sawyer/Yaml.C, and nlohmann::json for the JSON path). ROSE's binary-analysis tools load their
// partitioner and tool configuration documents through these entry points (e.g.
// Partitioner2::Configuration::loadFromFile), so the document text is untrusted input.
//
// Input layout: byte 0 selects the reader (even = Rose::Yaml::parseYaml, odd = Rose::Yaml::parseJson);
// the remaining bytes are the document. The parsed tree is walked and serialized back to YAML so the
// node accessors and the serializer run on whatever the parser produced.
//
// Errors are reported by these readers as C++ exceptions (Sawyer::Yaml::Exception for YAML,
// nlohmann::json::exception for JSON, both std::exception) — that is their documented contract, so
// they are caught. Sawyer ASSERT_* failures abort and are reported as crashes.
//
// No state is kept across inputs: every call builds and destroys its own Node tree.
#include <Rose/Yaml.h>

#include <cstddef>
#include <cstdint>
#include <exception>
#include <sstream>
#include <string>

namespace {

size_t walk(const Rose::Yaml::Node &node, unsigned depth) {
    size_t n = 1;
    if (depth > 256)
        return n;
    if (node.isScalar()) {
        n += node.as<std::string>().size();
    } else if (node.isMap() || node.isSequence()) {
        for (auto it = node.begin(); it != node.end(); ++it) {
            auto kv = *it;
            n += kv.first.size();
            n += walk(kv.second, depth + 1);
        }
    }
    return n;
}

} // namespace

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    if (size < 1)
        return 0;
    const bool json = (data[0] & 1) != 0;
    const std::string doc(reinterpret_cast<const char *>(data + 1), size - 1);
    try {
        Rose::Yaml::Node root = json ? Rose::Yaml::parseJson(doc) : Rose::Yaml::parseYaml(doc);
        volatile size_t sink = walk(root, 0);
        (void)sink;
        std::ostringstream out;
        Sawyer::Yaml::serialize(root, out);
    } catch (const std::exception &) {
    }
    return 0;
}
