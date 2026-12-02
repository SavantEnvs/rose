// rose-symexpr: ROSE's symbolic-expression text syntax through SymbolicExpressionParser::parse (the
// tokenizer, operator/width parsing and the expression builder).
#include "common.h"
#include <Rose/BinaryAnalysis/SymbolicExpressionParser.h>

using namespace Rose::BinaryAnalysis;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    roseFuzzInit();
    std::string text(reinterpret_cast<const char *>(data), size);
    try {
        SymbolicExpressionParser parser;
        SymbolicExpression::Ptr e = parser.parse(text);
        if (e) (void)e->nNodes();
    } catch (const std::exception &) {
    }
    return 0;
}
