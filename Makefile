# RTL Design Suite -- build & test with Icarus Verilog
#
#   make test        compile and run every self-checking testbench
#   make test-alu    run a single testbench (alu, counter, shift,
#                    moore, mealy, pwm)
#   make clean       remove simulation outputs
#
# Each testbench prints PASS/FAIL with its check count and exits non-zero
# on failure, so `make test` fails if any check fails.

IVERILOG ?= iverilog
VVP      ?= vvp
BUILD    := build
FLAGS    := -g2005 -Wall

TESTS := alu up_down_counter universal_shift_register \
         seq_detector_moore seq_detector_mealy pwm_generator

.PHONY: test clean $(addprefix test-,alu counter shift moore mealy pwm)

test: $(TESTS:%=$(BUILD)/tb_%.vvp)
	@fail=0; \
	for t in $(TESTS); do \
		echo "=== tb_$$t ==="; \
		$(VVP) $(BUILD)/tb_$$t.vvp || fail=1; \
	done; \
	if [ $$fail -ne 0 ]; then echo "RESULT: FAIL"; exit 1; fi; \
	echo "RESULT: ALL TESTBENCHES PASSED"

$(BUILD)/tb_%.vvp: rtl/%.v tb/tb_%.v
	@mkdir -p $(BUILD)
	$(IVERILOG) $(FLAGS) -o $@ rtl/$*.v tb/tb_$*.v

test-alu:     $(BUILD)/tb_alu.vvp
	$(VVP) $<
test-counter: $(BUILD)/tb_up_down_counter.vvp
	$(VVP) $<
test-shift:   $(BUILD)/tb_universal_shift_register.vvp
	$(VVP) $<
test-moore:   $(BUILD)/tb_seq_detector_moore.vvp
	$(VVP) $<
test-mealy:   $(BUILD)/tb_seq_detector_mealy.vvp
	$(VVP) $<
test-pwm:     $(BUILD)/tb_pwm_generator.vvp
	$(VVP) $<

clean:
	rm -rf $(BUILD)
