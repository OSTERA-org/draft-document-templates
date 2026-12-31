# Makefile for the OSTERA templates. Type make on its own to list the
# commands.

.DEFAULT_GOAL := help
.PHONY: help check

help:
	@echo "make check   Check that the LaTeX templates have the same official text as official-text"

check:
	@perl tools/check-official-text.pl
