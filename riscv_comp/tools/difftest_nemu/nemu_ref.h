#ifndef TOOLS_DIFFTEST_NEMU_NEMU_REF_H
#define TOOLS_DIFFTEST_NEMU_NEMU_REF_H

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

constexpr bool DIFFTEST_TO_DUT = false;
constexpr bool DIFFTEST_TO_REF = true;

struct NemuRegs {
    uint32_t gpr[32];
    uint32_t pc;
};

struct HexImage {
    std::vector<uint32_t> words;
    std::vector<uint8_t> bytes;
};

HexImage load_hex_image(const std::string& path, uint32_t fill_word, size_t pad_words);

class NemuRef {
public:
    explicit NemuRef(const std::string& so_path);
    ~NemuRef();

    NemuRef(const NemuRef&) = delete;
    NemuRef& operator=(const NemuRef&) = delete;

    void init();
    void load_memory(uint32_t addr, const void* data, size_t size);
    void set_regs(const NemuRegs& regs);
    NemuRegs get_regs();
    void exec(uint64_t n);

private:
    void* handle_;

    using InitFn = void (*)(int);
    using MemcpyFn = void (*)(uint32_t, void*, size_t, bool);
    using RegcpyFn = void (*)(void*, bool);
    using ExecFn = void (*)(uint64_t);

    InitFn difftest_init_;
    MemcpyFn rtl_difftest_memcpy_;
    RegcpyFn rtl_difftest_regcpy_;
    ExecFn rtl_difftest_exec_;
};

#endif
