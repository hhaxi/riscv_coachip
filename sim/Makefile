# Makefile for RISCV cpu design lab
RTL = -f ./files.f
SEED = 1
SRAM ?= 0
FSDB ?= 1
SRAM_MODEL ?= /home/library/tsmc65lp/sram/ts1n65lpll2048x64m8_220a/VERILOG/ts1n65lpll2048x64m8_220a_ss1p08v125c.v
#COVERAGE= -cm line+cond+fsm+tgl -cm_hier rv_hier
COVERAGE =
DEFINES =
EXTRA_SRCS =
WAVE_FILE = riscv.fsdb

ifeq ($(SRAM),1)
DEFINES += +define+USE_CONTEST_SRAM
EXTRA_SRCS += $(SRAM_MODEL)
endif

ifeq ($(FSDB),1)
DEFINES += +define+DUMP_FSDB
endif

default: clean test

test: compile run

run:
	./simv +vcs+loopdetect +vcs+loopreport -l simv.log +ntb_random_seed=$(SEED) $(COVERAGE)

compile :
	vcs     \
	    $(RTL) \
	    $(EXTRA_SRCS) \
	    $(DEFINES) \
	    -timescale=1ns/1ps \
	    -full64 +vc +v2k -sverilog -debug_access+all -kdb \
	    -LDFLAGS -Wl,--no-as-needed \
	    -cm line+cond+tgl+fsm \
	    -P ${VERDI_HOME}/share/PLI/VCS/LINUX64/novas.tab \
	    ${VERDI_HOME}/share/PLI/VCS/LINUX64/pli.a \
	    -timescale=1ns/1ps +notimingchecks +nospecify \
	    | tee compile.log

clean:
	rm -rf simv* csrc* *.tmp *.vpd *.key *.log *.fsdb novas.fsdb* verdiLog stack.info*

help:
	@echo ========================================================================
	@echo " USAGE: make target <SEED=xxx>                                        "
	@echo " ----------------------- Test TARGETS ------------------------------- "
	@echo " test    => Compiles TB and GOOD DUT files, runs the simulation.      "
	@echo " compile => Compiles the TB and DUT.                                  "
	@echo " run     => Runs the simulation.                                      "
	@echo " SRAM=1  => Enable contest SRAM macro model and USE_CONTEST_SRAM.     "
	@echo " FSDB=1  => Enable FSDB dump macro for Verdi.                         "
	@echo " SRAM_MODEL=/path/to/model.v => Override default SRAM model path.     "
	@echo " clean   => Removes all intermediate simv and log files.              "
	@echo " ----------------------- ADMINISTRATIVE TARGETS --------------------- "
	@echo " help    => Displays this message.                                    "
	@echo ========================================================================

verdi:
	verdi -autoalias -2012 -nologo -f files.f $(EXTRA_SRCS) -ssf $(WAVE_FILE) &
