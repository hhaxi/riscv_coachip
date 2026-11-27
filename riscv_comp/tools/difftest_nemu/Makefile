NEMU_SO ?=
PROGRAM ?= hex/spike_compatible.hex
CYCLES ?= 300
MAX_COMMITS ?= 0

.PHONY: run clean

run:
	bash tools/difftest_nemu/run_nemu_difftest.sh "$(NEMU_SO)" "$(PROGRAM)" "$(CYCLES)" "$(MAX_COMMITS)"

clean:
	rm -rf sim/nemu_obj
