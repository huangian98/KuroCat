#pragma once

#include <string>
#include <string_view>

namespace release_notes {

// The bundled GitHub notes use level-two headings, bullets, and inline code.
inline std::string plainText(std::string_view markdown) {
    std::string result;
    while (!markdown.empty()) {
        const auto newline = markdown.find('\n');
        auto line = markdown.substr(0, newline);
        if (line.substr(0, 3) == "## ") {
            line.remove_prefix(3);
        } else if (line.substr(0, 2) == "- ") {
            line.remove_prefix(2);
            result += "• ";
        }
        for (char ch : line) {
            if (ch != '`' && ch != '\r') result.push_back(ch);
        }
        if (newline == std::string_view::npos) break;
        result.push_back('\n');
        markdown.remove_prefix(newline + 1);
    }
    return result;
}

} // namespace release_notes
