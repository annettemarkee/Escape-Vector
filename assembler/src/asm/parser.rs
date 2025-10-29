use anyhow::Result;
use chumsky::prelude::*;

#[derive(Debug)]
struct Reg(u8);

#[derive(Debug)]
enum Instr {
    Add(Reg, Reg),
}

#[allow(clippy::let_and_return)]
fn parser<'src>() -> impl Parser<'src, &'src str, Instr> {
    let instr = recursive(|instr| {
        let spaces = any().filter(|c: &char| *c == ' ').repeated().at_least(1);

        let reg = just("$")
            .ignore_then(text::int(10))
            .map(|s: &str| Reg(s.parse().unwrap()));

        let add = text::ascii::keyword("add")
            .then_ignore(spaces)
            .then(reg)
            .then_ignore(spaces)
            .then(reg)
            .map(|((_, reg1), reg2)| Instr::Add(reg1, reg2));
        add.padded()
    });
    instr
}

pub fn parse_language(src: String) -> Result<()> {
    println!("{:#?}", parser().parse(&src));
    Ok(())
}
