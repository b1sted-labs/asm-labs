.PHONY: all build_libc build_syscalls prepare_dirs clean

all: build_libc build_syscalls

prepare_dirs:
	@mkdir -p build bin

build_libc: prepare_dirs
	nasm -f elf64 -g src/libc.asm -o build/libc.o
	gcc -m64 -o bin/libc build/libc.o -g -ggdb -no-pie -z noexecstack

build_syscalls: prepare_dirs
	nasm -f elf64 -g src/syscalls.asm -o build/syscalls.o
	ld -o bin/syscalls build/syscalls.o

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/*
	@echo "Done."
