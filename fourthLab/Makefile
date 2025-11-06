.PHONY: all build prepare_dirs clean

all: build

prepare_dirs:
	@mkdir -p build bin

build: prepare_dirs
	nasm -f elf64 -g -F dwarf src/io_signed.asm -o build/io_signed.o
	nasm -f elf64 -g -F dwarf src/array_processing.asm -o build/array_processing.o
	ld -m elf_x86_64 -o bin/array_processing build/array_processing.o build/io_signed.o

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/*
	@echo "Done."
	