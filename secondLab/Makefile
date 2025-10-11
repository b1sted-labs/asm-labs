.PHONY: all build_signed build_unsigned prepare_dirs clean

all: build_signed build_unsigned

prepare_dirs:
	@mkdir -p build bin

build_signed: prepare_dirs
	gcc -c -g -ggdb src/signed.c -o build/signed_c.o
	nasm -g -f elf64 src/signed_a.asm -o build/signed_a.o -F dwarf
	gcc -o bin/signed build/signed_a.o build/signed_c.o -m64 -no-pie -z noexecstack

build_unsigned: prepare_dirs
	gcc -c -g -ggdb src/unsigned.c -o build/unsigned_c.o
	nasm -g -f elf64 src/unsigned_a.asm -o build/unsigned_a.o -F dwarf
	gcc -o bin/unsigned build/unsigned_a.o build/unsigned_c.o -m64 -no-pie -z noexecstack

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/*
	@echo "Done."
