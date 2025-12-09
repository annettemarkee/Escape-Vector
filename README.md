# Invisible Salamanders

This project houses a custom CPU written in Verilog with various demos that integrates the following:

- VGA with a frame buffer
- ADC with 4 channels, for 2 joysticks
- A custom instructor set architecture
- A custom assembler to assist writing code

## File Structure 

`cpu` - internals for the CPU. Covers the ALU, the datapath, and the FSM to drive everything.

`cpu/top_level.v` - the top level module that should be loaded onto the board.

`memory` - dual port ram and the various binaries that contain sprite data and the final program.

`peripherals` - the code for various peripherals. VGA, ADC, and the clock (increments 1000 times per second).

`peripherals/old` - old peripheral code. This contains a custom memory arbiter to try to share the second port, but we had to scrap it last minute.

`program` - Frank code for the final program and a few demos.

`sprites` - all of the sprites for the game.

`util` - various utility files that aren't directly integrated into the project. Houses a seven segment converter and generated clock dividers for the VGA.

`frank-compiler` - code for Frank.

Test benches are included within `cpu/cpu_testing`, `cpu/alu/alu_testing`, `memory/memory_test`

## Frank

You will need Rust installed on your system. The recommended way is to use [rustup](https://rustup.rs/).

To build Frank, enter the frank-compiler directory and run:

```
$ cargo build --release
```

Now, to run it use:

```
$ ./target/release/frank assemble --help

Usage: frank assemble [OPTIONS] <FROM> [TO]

Arguments:
  <FROM>  
  [TO]    

Options:
  -v, --verilog  
  -p, --pretty   
  -s, --stdout   
  -h, --help     Print help
```

For the final program, run:

```
$ ./target/release/frank assemble ../program/final_code.fnk ../memory/final_program.fnk
```

The output file will be a series of binary words for Quartus to initialize the RAM with. Alternatively, you can format to Verilog code that will contain statements that set specific words of memory into the target code. This option was added because Questa couldn't properly load our binary files.
