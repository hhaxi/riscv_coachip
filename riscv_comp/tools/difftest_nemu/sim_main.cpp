#include "Vriscv.h"
#include "Vriscv___024root.h"
#include "nemu_ref.h"

#include <verilated.h>

#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <exception>
#include <iostream>
#include <string>

namespace {

constexpr uint32_t NOP = 0x00000013u;
constexpr uint32_t DEFAULT_RTL_PC_BASE = 0x00000000u;
constexpr uint32_t DEFAULT_REF_PC_BASE = 0x80000000u;

struct Options {
    std::string program = "hex/spike_compatible.hex";
    std::string nemu_so;
    uint32_t rtl_pc_base = DEFAULT_RTL_PC_BASE;
    uint32_t ref_pc_base = DEFAULT_REF_PC_BASE;
    int max_cycles = 300;
    int max_commits = 0;
    size_t pad_words = 4096;
};

uint32_t parse_u32(const char* text) {
    char* end = nullptr;
    const auto value = std::strtoul(text, &end, 0);
    if (end == text || *end != '\0') {
        throw std::runtime_error(std::string("bad integer: ") + text);
    }
    return static_cast<uint32_t>(value);
}

bool arg_value(const char* arg, const char* key, std::string& out) {
    const size_t n = std::strlen(key);
    if (std::strncmp(arg, key, n) == 0 && arg[n] == '=') {
        out = arg + n + 1;
        return true;
    }
    return false;
}

Options parse_options(int argc, char** argv) {
    Options opt;
    const char* env_so = std::getenv("NEMU_SO");
    if (env_so != nullptr) {
        opt.nemu_so = env_so;
    }

    for (int i = 1; i < argc; ++i) {
        std::string value;
        if (arg_value(argv[i], "+PROGRAM", value)) {
            opt.program = value;
        } else if (arg_value(argv[i], "+NEMU_SO", value)) {
            opt.nemu_so = value;
        } else if (arg_value(argv[i], "+CYCLES", value)) {
            opt.max_cycles = static_cast<int>(parse_u32(value.c_str()));
        } else if (arg_value(argv[i], "+MAX_COMMITS", value)) {
            opt.max_commits = static_cast<int>(parse_u32(value.c_str()));
        } else if (arg_value(argv[i], "+RTL_PC_BASE", value)) {
            opt.rtl_pc_base = parse_u32(value.c_str());
        } else if (arg_value(argv[i], "+REF_PC_BASE", value)) {
            opt.ref_pc_base = parse_u32(value.c_str());
        } else if (arg_value(argv[i], "+PAD_WORDS", value)) {
            opt.pad_words = parse_u32(value.c_str());
        }
    }

    if (opt.nemu_so.empty()) {
        throw std::runtime_error("NEMU_SO is required; pass +NEMU_SO=<path> or set env NEMU_SO");
    }
    return opt;
}

uint32_t normalize_pc(uint32_t pc, uint32_t base) {
    return pc - base;
}

uint32_t normalize_mapped_value(uint32_t value, uint32_t base, size_t mapped_bytes) {
    const uint64_t v = value;
    const uint64_t b = base;
    const uint64_t e = b + mapped_bytes;
    if (base != 0 && mapped_bytes != 0 && v >= b && v < e) {
        return value - base;
    }
    return value;
}

void tick_posedge(Vriscv& dut) {
    dut.clk = 1;
    dut.eval();
}

void tick_negedge(Vriscv& dut) {
    dut.clk = 0;
    dut.eval();
}

void init_rtl_memories(Vriscv___024root* root, const HexImage& image) {
    for (int i = 0; i < 1024; ++i) {
        root->riscv__DOT__U_IM__DOT__memory[i] = NOP;
        root->riscv__DOT__U_DM__DOT__memory[i] = 0;
    }
    for (int i = 0; i < 32; ++i) {
        root->riscv__DOT__U_RF__DOT__register[i] = 0;
    }

    const size_t copy_words = image.words.size() < 1024 ? image.words.size() : 1024;
    for (size_t i = 0; i < copy_words; ++i) {
        root->riscv__DOT__U_IM__DOT__memory[i] = image.words[i];
    }
}

struct DutCommit {
    uint32_t pc;
    uint32_t inst;
    bool rf_wen;
    uint32_t rd;
    uint32_t wdata;
};

DutCommit capture_commit(Vriscv___024root* root) {
    DutCommit commit{};
    commit.pc = root->riscv__DOT__memwb_PCA4 - 4u;
    commit.inst = root->riscv__DOT__U_IM__DOT__memory[(commit.pc >> 2) & 0x3ffu];
    commit.rf_wen = root->riscv__DOT__RFWrite && (root->riscv__DOT__WR != 0);
    commit.rd = root->riscv__DOT__WR & 0x1fu;
    commit.wdata = commit.rf_wen ? root->riscv__DOT__WD : 0u;
    return commit;
}

void print_commit_mismatch(const char* field, int commit_index, const DutCommit& dut,
                           const NemuRegs& before, const NemuRegs& after,
                           uint32_t ref_pc_base) {
    std::cerr << "DIFFTEST FAIL at commit " << commit_index << " (" << field << ")\n"
              << "  dut: pc=0x" << std::hex << dut.pc
              << " inst=0x" << dut.inst
              << " wen=" << std::dec << dut.rf_wen
              << " rd=x" << dut.rd
              << " wdata=0x" << std::hex << dut.wdata << "\n"
              << "  ref: pc=0x" << std::hex << before.pc
              << " norm_pc=0x" << normalize_pc(before.pc, ref_pc_base)
              << " rd_after=0x" << (dut.rd < 32 ? after.gpr[dut.rd] : 0) << "\n";
}

bool compare_one_commit(int commit_index, const DutCommit& dut, NemuRef& ref,
                        const HexImage& image, uint32_t rtl_pc_base, uint32_t ref_pc_base) {
    const NemuRegs before = ref.get_regs();
    const uint32_t dut_pc = normalize_pc(dut.pc, rtl_pc_base);
    const uint32_t ref_pc = normalize_pc(before.pc, ref_pc_base);
    if (dut_pc != ref_pc) {
        print_commit_mismatch("pc", commit_index, dut, before, before, ref_pc_base);
        return false;
    }
    const uint32_t ref_index = ref_pc >> 2;
    const uint32_t ref_inst = ref_index < image.words.size() ? image.words[ref_index] : NOP;
    if (dut.inst != ref_inst) {
        print_commit_mismatch("instruction", commit_index, dut, before, before, ref_pc_base);
        std::cerr << "  ref inst=0x" << std::hex << ref_inst << "\n";
        return false;
    }

    ref.exec(1);
    const NemuRegs after = ref.get_regs();
    if (dut.rf_wen) {
        const uint32_t dut_wdata = normalize_mapped_value(dut.wdata, rtl_pc_base, image.bytes.size());
        const uint32_t ref_wdata = normalize_mapped_value(after.gpr[dut.rd], ref_pc_base, image.bytes.size());
        if (dut_wdata != ref_wdata) {
            print_commit_mismatch("writeback", commit_index, dut, before, after, ref_pc_base);
            std::cerr << "  norm dut wdata=0x" << std::hex << dut_wdata
                      << " norm ref wdata=0x" << ref_wdata << "\n";
            return false;
        }
        for (uint32_t i = 1; i < 32; ++i) {
            if (i != dut.rd && after.gpr[i] != before.gpr[i]) {
                print_commit_mismatch("unexpected ref register change", commit_index, dut, before, after, ref_pc_base);
                std::cerr << "  changed x" << std::dec << i
                          << " before=0x" << std::hex << before.gpr[i]
                          << " after=0x" << after.gpr[i] << "\n";
                return false;
            }
        }
    } else {
        for (uint32_t i = 1; i < 32; ++i) {
            if (after.gpr[i] != before.gpr[i]) {
                print_commit_mismatch("unexpected ref writeback", commit_index, dut, before, after, ref_pc_base);
                std::cerr << "  changed x" << std::dec << i
                          << " before=0x" << std::hex << before.gpr[i]
                          << " after=0x" << after.gpr[i] << "\n";
                return false;
            }
        }
    }
    return true;
}

}  // namespace

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);

    try {
        const Options opt = parse_options(argc, argv);
        const HexImage image = load_hex_image(opt.program, NOP, opt.pad_words);

        NemuRef ref(opt.nemu_so);
        ref.init();
        ref.load_memory(opt.ref_pc_base, image.bytes.data(), image.bytes.size());
        NemuRegs initial{};
        initial.pc = opt.ref_pc_base;
        ref.set_regs(initial);

        Vriscv dut;
        auto* root = dut.rootp;
        dut.clk = 0;
        dut.rst = 1;
        dut.eval();
        init_rtl_memories(root, image);

        for (int i = 0; i < 3; ++i) {
            tick_posedge(dut);
            tick_negedge(dut);
        }
        dut.rst = 0;
        dut.eval();

        int commits = 0;
        for (int cycle = 1; cycle <= opt.max_cycles && !Verilated::gotFinish(); ++cycle) {
            if (root->riscv__DOT__memwb_valid) {
                const DutCommit commit = capture_commit(root);
                ++commits;
                if (!compare_one_commit(commits, commit, ref, image, opt.rtl_pc_base, opt.ref_pc_base)) {
                    return 1;
                }
                if (opt.max_commits > 0 && commits >= opt.max_commits) {
                    std::cout << "PASS: compared " << commits << " commits\n";
                    return 0;
                }
            }

            tick_posedge(dut);
            tick_negedge(dut);
        }

        std::cout << "PASS: compared " << commits << " commits in "
                  << opt.max_cycles << " cycles\n";
        return 0;
    } catch (const std::exception& ex) {
        std::cerr << "DIFFTEST ERROR: " << ex.what() << "\n";
        return 1;
    }
}
