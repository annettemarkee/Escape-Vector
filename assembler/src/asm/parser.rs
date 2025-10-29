use anyhow::Result;
use ariadne::{Color, Label, Report, ReportKind, Source};
use chumsky::prelude::*;

#[derive(Debug)]
struct Reg(u8);

#[derive(Debug)]
enum Instr {
    Add(Reg, Reg),
}

#[allow(clippy::let_and_return)]
fn parser<'src>() -> impl Parser<'src, &'src str, Vec<Instr>, extra::Err<Rich<'src, char>>> {
    let instr = {
        let spaces = any().filter(|c: &char| *c == ' ').repeated().at_least(1);

        let reg = just("$")
            .ignore_then(text::int(10))
            .map(|s: &str| Reg(s.parse().unwrap()));

        let add = text::ascii::keyword("add")
            .then_ignore(spaces)
            .then(reg)
            .then_ignore(spaces)
            .then(reg)
            .then_ignore(just(";").padded())
            .map(|((_, reg1), reg2)| Instr::Add(reg1, reg2));
        add.padded()
    };
    instr.repeated().collect()
}

pub fn parse_language(src: String) -> Result<()> {
    let (instrs, errs) = parser().parse(&src).into_output_errors();
    println!("{:#?}", instrs);

    errs.into_iter().for_each(|e| {
        Report::build(ReportKind::Error, ((), e.span().into_range()))
            .with_config(ariadne::Config::new().with_index_type(ariadne::IndexType::Byte))
            .with_message(e.to_string())
            .with_label(
                Label::new(((), e.span().into_range()))
                    .with_message(e.reason().to_string())
                    .with_color(Color::Red),
            )
            .finish()
            .print(Source::from(&src))
            .unwrap()
    });

    Ok(())
}
