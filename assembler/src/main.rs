use std::path::PathBuf;

use anyhow::Result;
use clap::{Parser, Subcommand};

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
        Commands::Assemble { from, to } => {}
    }

    Ok(())
}
