use std::collections::HashMap;

use crate::asm::{
    Span,
    eval::{EvalContext, eval_action},
    parser::Top,
};

#[derive(Clone, Debug, PartialEq)]
pub(super) enum IdentifierType {
    Memory,
    Function,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Identifier<'src> {
    span: Span,
    name: &'src str,
    tag: IdentifierType,
    size: usize,
}

#[derive(Clone, Debug, PartialEq)]
pub struct MachineCode(pub u16);

impl From<MachineCode> for u16 {
    fn from(value: MachineCode) -> Self {
        value.0
    }
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct SymbolTable<'src> {
    pub(super) symbols: HashMap<&'src str, Identifier<'src>>,
}

impl SymbolTable<'_> {
    pub fn empty<'src>() -> SymbolTable<'src> {
        SymbolTable {
            symbols: HashMap::new(),
        }
    }
}

pub(super) struct Variable {
    value: i64,
}

fn build_table<'src>(top: Top<'src>) -> SymbolTable<'src> {
    let mut symbols = HashMap::new();

    for store in top.stores {
        symbols.insert(
            store.name.0,
            Identifier {
                span: store.name.1,
                name: store.name.0,
                tag: IdentifierType::Memory,
                size: store.contents.len(),
            },
        );
    }

    for (name, function) in top.functions {
        let mut size: usize = 0;
        for action in function.body {
            let table = SymbolTable { symbols };
            size += eval_action(&action, &table, EvalContext::Sizing)
                .unwrap()
                .len();

            symbols = table.symbols;
        }

        symbols.insert(
            name,
            Identifier {
                name,
                size,
                tag: IdentifierType::Function,
                span: function.span,
            },
        );
    }

    SymbolTable { symbols }
}

pub(super) fn evaluate_with_symbols<'src>(top: Top<'src>) -> Vec<MachineCode> {
    Vec::new()
}

#[cfg(test)]
mod tests {
    use ariadne::{Color, Label, Report, ReportKind, sources};
    use chumsky::{Parser, error::Rich, input::Input, span::SimpleSpan};

    use crate::asm::{
        lexer::{Token, lexer},
        parser::top_parser,
    };

    use super::*;

    #[test]
    fn basic_sizing() {
        let filename = "basic_sizing";
        let lex = lexer();

        let src = r#"store memory_value = [0xFFFF];"#;

        let tokens = lex.parse(src).into_output().unwrap();
        let (top, errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        build_report(filename.to_string(), src.to_string(), errs);

        let table = build_table(top.unwrap());
        let mut expected = HashMap::new();
        expected.insert(
            "memory_value",
            Identifier {
                span: SimpleSpan {
                    start: 0,
                    end: 18,
                    context: (),
                },
                name: "memory_value",
                tag: IdentifierType::Memory,
                size: 1,
            },
        );
        assert_eq!(expected, table.symbols)
    }

    #[test]
    fn multiple_sizing() {
        let filename = "basic_sizing";
        let lex = lexer();

        let src = r#"store memory_value = [0xFFFF, 0xF0F0, 0x0000];"#;

        let tokens = lex.parse(src).into_output().unwrap();
        let (top, errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        build_report(filename.to_string(), src.to_string(), errs);

        let table = build_table(top.unwrap());
        let mut expected = HashMap::new();
        expected.insert(
            "memory_value",
            Identifier {
                span: SimpleSpan {
                    start: 0,
                    end: 18,
                    context: (),
                },
                name: "memory_value",
                tag: IdentifierType::Memory,
                size: 3,
            },
        );
        assert_eq!(expected, table.symbols)
    }

    #[test]
    fn function_sizing() {
        let filename = "basic_sizing";
        let lex = lexer();

        let src = r#"fn test_function() {
            add $0 $1;
            add $1 $2;
        }"#;

        let tokens = lex.parse(src).into_output().unwrap();
        let (top, errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        build_report(filename.to_string(), src.to_string(), errs);

        let table = build_table(top.unwrap());
        let mut expected = HashMap::new();
        expected.insert(
            "test_function",
            Identifier {
                span: SimpleSpan {
                    start: 0,
                    end: 18,
                    context: (),
                },
                name: "test_function",
                tag: IdentifierType::Function,
                size: 2,
            },
        );
        assert_eq!(expected, table.symbols)
    }

    fn build_report(filename: String, src: String, errs: Vec<Rich<'_, Token<'_>>>) {
        errs.into_iter()
            .map(|e| e.map_token(|tok| tok.to_string()))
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
    }
}
