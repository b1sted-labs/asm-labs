.PHONY: all build prepare_dirs clean

all: build

prepare_dirs:
	@mkdir -p build bin

build: prepare_dirs
	nasm -f elf64 -g -F dwarf src/io_float.asm -o build/io_float.o
	nasm -f elf64 -g -F dwarf src/compute_float.asm -o build/compute_float.o
	ld -m elf_x86_64 -o bin/compute_float build/compute_float.o build/io_float.o

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/*
	@echo "Done."
	