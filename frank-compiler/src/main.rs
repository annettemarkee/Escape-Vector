use std::{
    fs::{File, create_dir_all},
    io::{BufWriter, Write},
    path::PathBuf,
};

use anyhow::Result;
use clap::{Parser, Subcommand};

use crate::asm::assemble;

mod asm;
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
        to: PathBuf,

        #[arg(short, long)]
        verilog: bool,
    },
}

fn main() -> Result<()> {
    let cli = Cli::parse();

    match cli.command {
        Commands::Assemble { from, to, verilog } => {
            let src = std::fs::read_to_string(&from)?;

            let machine = assemble(from.to_string_lossy().to_string(), src);
            if let Some(code) = machine {
                let parent = to
                    .parent()
                    .map(Ok)
                    .unwrap_or(Err(anyhow::anyhow!("No parent directory")))?;
                create_dir_all(parent)?;
                let file = File::create(to)?;
                let mut writer = BufWriter::new(file);

                if verilog {
                    for line in code {
                        writeln!(writer, "{:016b}", line)?
                    }
                } else {
                    for line in code {
                        writeln!(writer, "{:016b}", line)?
                    }
                }

                println!("Compiled")
            }
        }
    }

    Ok(())
}
