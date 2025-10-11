.PHONY: all build_signed prepare_dirs clean

all: build_signed

prepare_dirs:
	@mkdir -p build bin

build_signed: prepare_dirs
	gcc -c -g -ggdb src/signed.c -o build/signed_c.o
	nasm -g -f elf64 src/signed_a.asm -o build/signed_a.o -F dwarf
	gcc -o bin/signed build/signed_a.o build/signed_c.o -m64 -no-pie -z noexecstack

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/*
	@echo "Done."
