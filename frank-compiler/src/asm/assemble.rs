use anyhow::Result;
use ariadne::{Color, Label, Report, ReportKind, Source, sources};
use chumsky::prelude::*;

use crate::asm::{
    Error,
    lexer::lexer,
    parser::top_parser,
    symbols::{MachineCode, evaluate_with_symbols},
};

pub fn assemble<'src>(filename: String, src: String) -> Option<Vec<u16>> {
    let lex = lexer();

    let (tokens, mut errs) = lex.parse(&src).into_output_errors();

    let (parse_errs, code) = if let Some(tokens) = &tokens {
        let (ast, parse_errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();
        if let Some(res) = ast.filter(|_| parse_errs.len() + errs.len() == 0) {
            let code = evaluate_with_symbols(res);
            (parse_errs, Some(code.into_iter().map(u16::from).collect()))
        } else {
            (parse_errs, None)
        }
    } else {
        (vec![], None)
    };
    errs.into_iter()
        .map(|e| e.map_token(|c| c.to_string()))
        .chain(
            parse_errs
                .into_iter()
                .map(|e| e.map_token(|tok| tok.to_string())),
        )
        .for_each(|e| {
            Report::build(ReportKind::Error, (filename.clone(), e.span().into_range()))
                .with_config(ariadne::Config::new().with_index_type(ariadne::IndexType::Byte))
                .with_message(e.to_string())
                .with_label(
                    Label::new((filename.clone(), e.span().into_range()))
                        .with_message(e.reason().to_string())
                        .with_color(Color::Red),
                )
                .with_labels(e.contexts().map(|(label, span)| {
                    Label::new((filename.clone(), span.into_range()))
                        .with_message(format!("while parsing this {label}"))
                        .with_color(Color::Yellow)
                }))
                .finish()
                .print(sources([(filename.clone(), src.clone())]))
                .unwrap()
        });
    code
}
