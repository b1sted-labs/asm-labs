.PHONY: all prepare_dirs build_8bit clean

all: build_8bit

prepare_dirs:
	@mkdir -p build bin

build_8bit: prepare_dirs
	gcc -c -g -ggdb -o build/main_8bit.o src/main_8bit.c
	nasm -g -f elf64 src/calc_8bit.asm -o build/calc_8bit.o -F dwarf
	gcc -o bin/8_bit build/calc_8bit.o build/main_8bit.o -m64 -no-pie -z noexecstack

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/*
	@echo "Done."
	