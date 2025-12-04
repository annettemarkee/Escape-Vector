use std::{
    env::{current_dir, set_current_dir},
    fs::{File, create_dir_all},
    io::{self, BufWriter, Stdout, Write},
    path::PathBuf,
};

use anyhow::Result;
use clap::{Parser, Subcommand};

use crate::asm::assemble;

mod asm;
mod images;
mod instructions;

#[derive(Parser)]
#[command(name = "assembler")]
struct Cli {
    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand)]
enum Commands {
    Assemble {
        from: PathBuf,
        to: Option<PathBuf>,

        #[arg(short, long)]
        verilog: bool,

        #[arg(short, long)]
        pretty: bool,

        #[arg(short, long)]
        stdout: bool,
    },
}

enum OutWriter {
    File(BufWriter<File>),
    Stdout(Stdout),
}

impl io::Write for OutWriter {
    fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
        match self {
            OutWriter::File(file) => file.write(buf),
            OutWriter::Stdout(out) => out.write(buf),
        }
    }

    fn flush(&mut self) -> io::Result<()> {
        match self {
            OutWriter::File(file) => file.flush(),
            OutWriter::Stdout(out) => out.flush(),
        }
    }
}

fn main() -> Result<()> {
    let cli = Cli::parse();

    match cli.command {
        Commands::Assemble {
            from,
            to,
            verilog,
            pretty,
            stdout,
        } => {
            if pretty && verilog {
                return Err(anyhow::anyhow!(
                    "--verilog and --pretty are mutually exclusive"
                ));
            }

            let src = std::fs::read_to_string(&from)?;

            let current = current_dir()?;
            if let Some(parent) = from.parent() {
                set_current_dir(parent)?;
            }

            let machine = assemble(from.to_string_lossy().to_string(), src);
            set_current_dir(current)?;
            if let Some(code) = machine {
                let mut writer = if let Some(to_path) = to {
                    if stdout {
                        return Err(anyhow::anyhow!(
                            "stdout and destination cannot both be specified!"
                        ));
                    }

                    let parent = to_path
                        .parent()
                        .map(Ok)
                        .unwrap_or(Err(anyhow::anyhow!("No parent directory")))?;
                    create_dir_all(parent)?;
                    let file = File::create(to_path)?;
                    OutWriter::File(BufWriter::new(file))
                } else if stdout {
                    OutWriter::Stdout(io::stdout())
                } else {
                    return Err(anyhow::anyhow!(
                        "If no target path specified, --stdout must be given"
                    ));
                };

                if verilog {
                    for (i, line) in code.into_iter().enumerate() {
                        writeln!(writer, "ram[{}] = 16'b{:016b};", i, u16::from(line))?
                    }
                } else if pretty {
                    for (i, line) in code.into_iter().enumerate() {
                        writeln!(writer, "{:03X} {}", i, line)?
                    }
                } else {
                    for line in code {
                        writeln!(writer, "{:016b}", u16::from(line))?
                    }
                }
                if !stdout {
                    println!("Compiled")
                }
            }
        }
    }

    Ok(())
}
