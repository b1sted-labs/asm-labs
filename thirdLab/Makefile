.PHONY: all build_signed prepare_dirs clean

all: build_signed

prepare_dirs:
	@mkdir -p build bin

build_signed: prepare_dirs
	nasm -f elf64 -g -F dwarf src/io_signed.asm -o build/io_signed.o
	nasm -f elf64 -g -F dwarf src/signed_a.asm -o build/signed_a.o
	ld -m elf_x86_64 -o bin/signed build/signed_a.o build/io_signed.o

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/*
	@echo "Done."
	