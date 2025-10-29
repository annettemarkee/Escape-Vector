use std::path::PathBuf;

use anyhow::Result;
use clap::{Parser, Subcommand};

use crate::asm::parser::parse_language;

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
    Assemble { from: PathBuf, to: PathBuf },
}

fn main() -> Result<()> {
    let cli = Cli::parse();

    match cli.command {
        Commands::Assemble { from, to } => {
            let src = std::fs::read_to_string(&from)?;
            parse_language(src)?;
        }
    }

    Ok(())
}
