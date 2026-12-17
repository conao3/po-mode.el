EMACS ?= emacs
ELISP := po-compat.el po-mode.el start-po.el
TEST_ELISP := test/po-mode-test.el test/po-mode-checkdoc.el

.PHONY: check byte-compile checkdoc test
check: byte-compile checkdoc test

byte-compile:
	@work=$$(mktemp -d "$(CURDIR)/.po-mode-build.XXXXXX") || exit 1; \
	trap 'rm -rf -- "$$work"' EXIT; \
	cp $(ELISP) $(TEST_ELISP) "$$work" && cd "$$work" && \
	"$(EMACS)" -Q --batch -L . --eval '(setq byte-compile-error-on-warn t)' \
	  -f batch-byte-compile $(ELISP) $(notdir $(TEST_ELISP))

checkdoc:
	"$(EMACS)" -Q --batch -l test/po-mode-checkdoc.el -f po-mode-checkdoc-batch \
	  $(ELISP) $(TEST_ELISP)

test:
	TMPDIR="$(CURDIR)" "$(EMACS)" -Q --batch -L . \
	  -l test/po-mode-test.el -f ert-run-tests-batch-and-exit
