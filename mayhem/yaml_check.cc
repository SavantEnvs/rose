// Known-answer driver for mayhem/test.sh: parses a YAML (or, with --json, JSON) document through
// Rose::Yaml and prints the resulting tree in a canonical, line-oriented form, so test.sh can diff it
// against a golden file. Built with the project's normal flags by mayhem/build.sh.
#include <Rose/Yaml.h>

#include <fstream>
#include <iostream>
#include <sstream>
#include <string>

static void dump(const Rose::Yaml::Node &node, const std::string &path) {
    if (node.isScalar()) {
        std::cout << path << " = \"" << node.as<std::string>() << "\"\n";
    } else if (node.isMap()) {
        std::cout << path << " : map[" << node.size() << "]\n";
        for (auto it = node.begin(); it != node.end(); ++it) {
            auto kv = *it;
            dump(kv.second, path + "." + kv.first);
        }
    } else if (node.isSequence()) {
        std::cout << path << " : seq[" << node.size() << "]\n";
        size_t i = 0;
        for (auto it = node.begin(); it != node.end(); ++it, ++i)
            dump((*it).second, path + "[" + std::to_string(i) + "]");
    } else {
        std::cout << path << " : none\n";
    }
}

int main(int argc, char *argv[]) {
    bool json = false;
    int i = 1;
    if (i < argc && std::string(argv[i]) == "--json") {
        json = true;
        ++i;
    }
    if (i + 1 != argc) {
        std::cerr << "usage: " << argv[0] << " [--json] FILE\n";
        return 2;
    }
    std::ifstream f(argv[i]);
    std::stringstream ss;
    ss << f.rdbuf();
    try {
        Rose::Yaml::Node root = json ? Rose::Yaml::parseJson(ss.str()) : Rose::Yaml::parseYaml(ss.str());
        dump(root, "$");
        std::cout << "--- serialized\n";
        Sawyer::Yaml::serialize(root, std::cout);
        std::cout << "\n";
    } catch (const std::exception &e) {
        std::cout << "error: " << e.what() << "\n";
        return 1;
    }
    return 0;
}
