.PHONY: all build prepare_dirs clean

all: build

prepare_dirs:
	@mkdir -p build bin

build: prepare_dirs
	nasm -f elf64 -g src/first.asm -o build/first.o
	ld -o bin/first build/first.o

clean:
	@echo "Cleaning project..."
	rm -f build/*.o
	rm -f bin/first
	@echo "Done."
