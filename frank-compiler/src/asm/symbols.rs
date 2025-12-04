use std::{cmp::Ordering, collections::HashMap, fmt::Display};

use indexmap::IndexMap;

use crate::{
    asm::{
        Error, Span,
        eval::{EvalFields, EvalType, eval_consts, eval_function, eval_num_expr},
        param::Parameters,
        parser::Top,
    },
    images::Palette,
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
    pub(super) tag: IdentifierType,
    size: usize,
    pub(super) location: Option<usize>,
}

#[derive(Clone, Debug, PartialEq)]
pub struct MachineCode {
    pub code: u16,
    repr: String,
    context: Option<String>,
}

impl MachineCode {
    pub fn new(code: u16, repr: String) -> MachineCode {
        MachineCode {
            code,
            repr,
            context: None,
        }
    }

    pub fn with_context(self, context: String) -> MachineCode {
        MachineCode {
            context: Some(context),
            ..self
        }
    }
}

impl Display for MachineCode {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(
            f,
            "{} {}",
            self.context.clone().unwrap_or("".to_string()),
            self.repr
        )
    }
}

impl From<MachineCode> for u16 {
    fn from(value: MachineCode) -> Self {
        value.code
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

fn build_table<'src>(top: &Top<'src>) -> Result<SymbolTable<'src>, Error> {
    let mut symbols = HashMap::new();

    for store in &top.stores {
        symbols.insert(
            store.name.0,
            Identifier {
                span: store.name.1,
                name: store.name.0,
                tag: IdentifierType::Memory,
                size: store.contents.len(),
                location: None,
            },
        );
    }

    let fields = EvalFields {
        parameters: &Parameters::default(),
        table: &SymbolTable::empty(),
        const_variables: &HashMap::new(),
        context: EvalType::Final,
        inline_functions: &IndexMap::new(),
        functions: &HashMap::new(),
    };

    for image in &top.images {
        let width = eval_num_expr(&image.width, &HashMap::new(), &fields)?.num(image.width.1)?;
        let height = eval_num_expr(&image.height, &HashMap::new(), &fields)?.num(image.height.1)?;
        symbols.insert(
            image.name.0,
            Identifier {
                span: image.name.1,
                name: image.name.0,
                tag: IdentifierType::Memory,
                size: (width * height / 4) as usize, // TODO: magic number alert
                location: None,
            },
        );
    }

    // Make sure we have access to everything
    for (name, function) in &top.functions {
        symbols.insert(
            name,
            Identifier {
                name,
                size: 0, // temporary value
                span: function.span,
                tag: IdentifierType::Function,
                location: None,
            },
        );
    }

    for (name, function) in &top.functions {
        let mut size: usize = 0;
        let table = SymbolTable { symbols };
        size += eval_function(
            function,
            Some(name),
            &table,
            &top.consts,
            EvalType::Sizing,
            &top.inline,
            &top.functions,
        )?
        .len();

        symbols = table.symbols;

        symbols.insert(
            name,
            Identifier {
                name,
                size,
                tag: IdentifierType::Function,
                span: function.span,
                location: None,
            },
        );
    }

    Ok(SymbolTable { symbols })
}

pub(super) fn evaluate_with_symbols<'src>(top: Top<'src>) -> Result<Vec<MachineCode>, Error> {
    let mut table = build_table(&top)?;
    let mut location: usize = 0;
    // Incredibly naive placement function, technically doesn't matter. Sorted to make it
    // deterministic at least
    let mut values: Vec<_> = table.symbols.values_mut().collect();
    values.sort_by(|a, b| {
        if a.name == "main" {
            return Ordering::Less;
        }
        if b.name == "main" {
            return Ordering::Greater;
        }
        a.name.cmp(b.name)
    });
    for ident in values {
        ident.location = Some(location);
        location += ident.size;
    }

    let mut instructions: Vec<(usize, Vec<MachineCode>)> = Vec::new();

    let parameters = Parameters::default();

    for (name, func) in &top.functions {
        let symbol = table.symbols.get(name).expect("Function should be indexed");
        let function_instructions = eval_function(
            func,
            Some(name),
            &table,
            &top.consts,
            EvalType::Final,
            &top.inline,
            &top.functions,
        )?;
        instructions.push((symbol.location.unwrap(), function_instructions));
    }

    let consts = eval_consts(&top.consts, &parameters)?;
    for store in top.stores {
        let symbol = table
            .symbols
            .get(&store.name.0)
            .expect("Symbol should be indexed");

        let mut memory_contents = Vec::new();
        for content in store.contents {
            let fields = EvalFields {
                parameters: &parameters,
                table: &SymbolTable::empty(),
                const_variables: &consts,
                context: EvalType::Final,
                inline_functions: &IndexMap::new(),
                functions: &HashMap::new(),
            };

            let memory = eval_num_expr(&content, &HashMap::new(), &fields).unwrap();
            let num = memory.num(content.1).unwrap();
            memory_contents.push(MachineCode {
                code: num as u16,
                repr: format!("store: {}", num),
                context: None,
            });
        }
        instructions.push((symbol.location.unwrap(), memory_contents));
    }

    let palette = Palette::base(); // TODO: not customizable at all right now

    for image in &top.images {
        let symbol = table
            .symbols
            .get(&image.name.0)
            .expect("Symbol should be indexed");

        let contents = palette.convert_image(image.path.0).map_err(|err| Error {
            span: image.span,
            msg: err.to_string(),
        })?;
        if contents.len() != symbol.size {
            println!("{}, {}", contents.len(), symbol.size);
            return Err(Error {
                span: image.span,
                msg: "Size mismatch for image".to_string(),
            });
        }

        instructions.push((symbol.location.unwrap(), contents));
    }

    instructions.sort_by_key(|c| c.0);
    let mut constructed_code = Vec::new();

    let mut last_index: usize = 0;
    for (code_location, mut c) in instructions {
        assert!(last_index <= code_location);
        while last_index < code_location {
            constructed_code.push(MachineCode {
                code: 0u16,
                repr: "filler".to_string(),
                context: None,
            });
            last_index += 1;
        }
        let size = c.len();
        constructed_code.append(&mut c);
        last_index += size;
    }

    assert!(location == last_index);

    Ok(constructed_code)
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

        let src = r#"store memory_value = [0xFFFF]; fn main() { #init(); } inline init() {}"#;

        let tokens = lex.parse(src).into_output().unwrap();
        let (top, errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        let is_empty = errs.is_empty();

        build_report(filename.to_string(), src.to_string(), errs);

        assert!(is_empty);

        let table = build_table(&top.unwrap()).unwrap();
        let mut expected = HashMap::new();
        expected.insert(
            "memory_value",
            Identifier {
                location: None,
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
        expected.insert(
            "main",
            Identifier {
                location: None,
                span: SimpleSpan {
                    start: 31,
                    end: 40,
                    context: (),
                },
                name: "main",
                tag: IdentifierType::Function,
                size: 0,
            },
        );
        assert_eq!(expected, table.symbols)
    }

    #[test]
    fn multiple_sizing() {
        let filename = "basic_sizing";
        let lex = lexer();

        let src = r#"store memory_value = [0xFFFF, 0xF0F0, 0x0000]; fn main() { #init(); } inline init() {} "#;

        let tokens = lex.parse(src).into_output().unwrap();
        let (top, errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        let is_empty = errs.is_empty();

        build_report(filename.to_string(), src.to_string(), errs);

        assert!(is_empty);

        let table = build_table(&top.unwrap()).unwrap();
        let mut expected = HashMap::new();
        expected.insert(
            "memory_value",
            Identifier {
                location: None,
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
        expected.insert(
            "main",
            Identifier {
                location: None,
                span: SimpleSpan {
                    start: 47,
                    end: 56,
                    context: (),
                },
                name: "main",
                tag: IdentifierType::Function,
                size: 0,
            },
        );
        assert_eq!(expected, table.symbols)
    }

    #[test]
    fn function_sizing() {
        let filename = "basic_sizing";
        let lex = lexer();

        let src = r#"fn main() {
            #init();
            add $0 $1;
            add $1 $2;
        } 
        inline init() {} "#;

        let tokens = lex.parse(src).into_output().unwrap();
        let (top, errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        let is_empty = errs.is_empty();

        build_report(filename.to_string(), src.to_string(), errs);

        assert!(is_empty);

        let table = build_table(&top.unwrap()).unwrap();
        let mut expected = HashMap::new();
        expected.insert(
            "main",
            Identifier {
                location: None,
                span: SimpleSpan {
                    start: 0,
                    end: 9,
                    context: (),
                },
                name: "main",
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
