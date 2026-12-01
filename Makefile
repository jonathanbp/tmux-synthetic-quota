SCRIPT   = synthetic-quota.sh
DEST_DIR = $(HOME)/.local/bin
DEST     = $(DEST_DIR)/tmux-synthetic-quota

.PHONY: install uninstall

install:
	mkdir -p $(DEST_DIR)
	install -m 755 $(SCRIPT) $(DEST)
	@echo "Installed to $(DEST)"
	@echo ""
	@echo "Add to your tmux.conf status-right (see README.md)."

uninstall:
	rm -f $(DEST)
	@echo "Removed $(DEST)"
