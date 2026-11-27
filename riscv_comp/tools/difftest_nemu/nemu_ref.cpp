#include "nemu_ref.h"

#include <dlfcn.h>

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <sstream>
#include <stdexcept>

namespace {

std::string strip_comment(std::string line) {
    const auto slash = line.find("//");
    if (slash != std::string::npos) {
        line.resize(slash);
    }
    const auto hash = line.find('#');
    if (hash != std::string::npos) {
        line.resize(hash);
    }
    return line;
}

std::string trim(const std::string& text) {
    size_t first = 0;
    while (first < text.size() && std::isspace(static_cast<unsigned char>(text[first]))) {
        ++first;
    }
    size_t last = text.size();
    while (last > first && std::isspace(static_cast<unsigned char>(text[last - 1]))) {
        --last;
    }
    return text.substr(first, last - first);
}

uint32_t parse_hex_u32(const std::string& token) {
    char* end = nullptr;
    const auto value = std::strtoul(token.c_str(), &end, 16);
    if (end == token.c_str() || *end != '\0') {
        throw std::runtime_error("bad hex token: " + token);
    }
    return static_cast<uint32_t>(value);
}

void append_word_le(std::vector<uint8_t>& out, uint32_t word) {
    out.push_back(static_cast<uint8_t>(word));
    out.push_back(static_cast<uint8_t>(word >> 8));
    out.push_back(static_cast<uint8_t>(word >> 16));
    out.push_back(static_cast<uint8_t>(word >> 24));
}

void* load_symbol(void* handle, const char* name, bool required) {
    dlerror();
    void* sym = dlsym(handle, name);
    const char* error = dlerror();
    if (required && (error != nullptr || sym == nullptr)) {
        throw std::runtime_error(std::string("missing NEMU symbol: ") + name);
    }
    return sym;
}

void preload_optional_global(const char* name) {
    dlopen(name, RTLD_NOW | RTLD_GLOBAL);
}

void preload_nemu_dependencies() {
    preload_optional_global("libtinfo.so.6");
    preload_optional_global("libncursesw.so.6");
    preload_optional_global("libncurses.so.6");
    preload_optional_global("libhistory.so.8");
    preload_optional_global("libhistory.so");
    preload_optional_global("libreadline.so.8");
    preload_optional_global("libreadline.so");
}

}  // namespace

HexImage load_hex_image(const std::string& path, uint32_t fill_word, size_t pad_words) {
    std::ifstream input(path);
    if (!input) {
        throw std::runtime_error("cannot open hex file: " + path);
    }

    std::vector<uint32_t> sparse;
    size_t index = 0;
    std::string line;
    while (std::getline(input, line)) {
        line = trim(strip_comment(line));
        if (line.empty()) {
            continue;
        }

        std::istringstream iss(line);
        std::string token;
        while (iss >> token) {
            if (!token.empty() && token[0] == '@') {
                index = parse_hex_u32(token.substr(1));
                if (sparse.size() < index) {
                    sparse.resize(index, fill_word);
                }
                continue;
            }
            if (sparse.size() <= index) {
                sparse.resize(index + 1, fill_word);
            }
            sparse[index++] = parse_hex_u32(token);
        }
    }

    if (sparse.size() < pad_words) {
        sparse.resize(pad_words, fill_word);
    }

    HexImage image;
    image.words = sparse;
    image.bytes.reserve(image.words.size() * 4);
    for (uint32_t word : image.words) {
        append_word_le(image.bytes, word);
    }
    return image;
}

NemuRef::NemuRef(const std::string& so_path)
    : handle_(nullptr),
      difftest_init_(nullptr),
      rtl_difftest_memcpy_(nullptr),
      rtl_difftest_regcpy_(nullptr),
      rtl_difftest_exec_(nullptr) {
    preload_nemu_dependencies();
    handle_ = dlopen(so_path.c_str(), RTLD_NOW | RTLD_LOCAL);
    if (handle_ == nullptr) {
        throw std::runtime_error(std::string("dlopen failed: ") + dlerror());
    }

    difftest_init_ = reinterpret_cast<InitFn>(load_symbol(handle_, "difftest_init", false));
    rtl_difftest_memcpy_ = reinterpret_cast<MemcpyFn>(load_symbol(handle_, "rtl_difftest_memcpy", true));
    rtl_difftest_regcpy_ = reinterpret_cast<RegcpyFn>(load_symbol(handle_, "rtl_difftest_regcpy", true));
    rtl_difftest_exec_ = reinterpret_cast<ExecFn>(load_symbol(handle_, "rtl_difftest_exec", true));
}

NemuRef::~NemuRef() {
    if (handle_ != nullptr) {
        dlclose(handle_);
    }
}

void NemuRef::init() {
    if (difftest_init_ != nullptr) {
        difftest_init_(0);
    }
}

void NemuRef::load_memory(uint32_t addr, const void* data, size_t size) {
    rtl_difftest_memcpy_(addr, const_cast<void*>(data), size, DIFFTEST_TO_REF);
}

void NemuRef::set_regs(const NemuRegs& regs) {
    NemuRegs copy = regs;
    rtl_difftest_regcpy_(&copy, DIFFTEST_TO_REF);
}

NemuRegs NemuRef::get_regs() {
    NemuRegs regs{};
    rtl_difftest_regcpy_(&regs, DIFFTEST_TO_DUT);
    return regs;
}

void NemuRef::exec(uint64_t n) {
    rtl_difftest_exec_(n);
}

