use std::collections::HashMap;

use ariadne::{Color, Label, Report, ReportKind, sources};
use chumsky::prelude::*;

use crate::asm::{
    lexer::lexer,
    parser::{Argument, Top, top_parser},
    symbols::{MachineCode, evaluate_with_symbols},
};

fn check_arrangement_errors(top: &Top) -> Vec<Rich<'static, char>> {
    let mut errs = Vec::new();
    if !top.functions.contains_key("main") {
        errs.push(Rich::custom(
            SimpleSpan {
                start: 0,
                end: 1,
                context: (),
            },
            "No function with name 'main'",
        ));
    }
    for inline in top.inline.values() {
        if let Some(arg) = inline
            .out
            .iter()
            .find(|(a, _)| matches!(a, Argument::Num(_)))
        {
            errs.push(Rich::custom(
                arg.1,
                "Inline outputs must be register types, not numeric types (i.e. $out)",
            ));
        }

        let vars: Vec<_> = inline
            .args
            .iter()
            .map(|a| (a.0.name(), a.1))
            .chain(inline.out.iter().map(|a| (a.0.name(), a.1)))
            .collect();

        let mut counts = HashMap::new();
        for (key, _) in &vars {
            *counts.entry(*key).or_insert(0usize) += 1;
        }

        let duplicates: Vec<_> = counts
            .into_iter()
            .filter(|(_, c)| *c > 1)
            .map(|(k, _)| k)
            .collect();

        for dup in duplicates {
            let var = vars.iter().rfind(|a| a.0 == dup).unwrap();
            errs.push(Rich::custom(
                var.1,
                format!("Argument/output '{}' declared more than once", var.0),
            ))
        }
    }
    errs
}

pub fn assemble(filename: String, src: String) -> Option<Vec<MachineCode>> {
    let lex = lexer();

    let (tokens, mut errs) = lex.parse(&src).into_output_errors();

    let (parse_errs, code) = if let Some(tokens) = &tokens {
        let (top, parse_errs) = top_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        if let Some(res) = top.filter(|_| parse_errs.len() + errs.len() == 0) {
            let mut top_errors = check_arrangement_errors(&res);
            let is_empty = top_errors.is_empty();
            errs.append(&mut top_errors);

            if is_empty {
                let code_res = evaluate_with_symbols(res);
                match code_res {
                    Ok(code) => (parse_errs, Some(code)),
                    Err(e) => {
                        errs.push(Rich::custom(e.span, e.msg));
                        (parse_errs, None)
                    }
                }
            } else {
                (parse_errs, None)
            }
        } else {
            (parse_errs, None)
        }
    } else {
        (vec![], None)
    };
    build_report(
        filename,
        &src,
        errs.into_iter()
            .map(|e| e.map_token(|c| c.to_string()))
            .chain(
                parse_errs
                    .into_iter()
                    .map(|e| e.map_token(|tok| tok.to_string())),
            )
            .collect(),
    );
    code
}

fn build_report(filename: String, src: &str, errs: Vec<Rich<'_, String>>) {
    errs.into_iter().for_each(|e| {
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
            .print(sources([(filename.clone(), src)]))
            .unwrap()
    });
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn single_instruction() {
        let filename = "single_instruction";
        let src = r#"
            inline init() {}

            fn main() {
                #init();
                add $1 $0;
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0000000000000001u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn let_keyword() {
        let filename = "single_instruction";
        let src = r#"
            inline init() {}

            fn main() {
                #init();
                let var = 1 + 2;
                add $var $0;
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0000000000000011u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn let_multiple_keyword() {
        let filename = "single_instruction";
        let src = r#"
            inline init() {}
            fn main() {
                #init();
                let var = 1 + 2;
                let var2 = var + 2;
                add $var2 $0;
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0000000000000101u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn let_shadow() {
        let filename = "single_instruction";
        let src = r#"
            inline init() {}
            fn main() {
                #init();
                let var = 1 + 2;
                let var = var + 2;
                add $var $0;
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0000000000000101u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn store_keyword() {
        let filename = "single_instruction";
        let src = r#"
            inline init() {}
            store in_binary = [0x0001, 0x002];
            fn main() {
                #init();
                addi $1 in_binary;
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0001000000010001u16, 1, 2];
        assert_eq!(code, expected);
    }

    #[test]
    fn const_keyword() {
        let filename = "const_keyword";
        let src = r#"
            inline init() {}

            const const_var = 2;
            fn main() {
                #init();
                add $const_var $0;
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0000000000000010u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn inline_simple() {
        let filename = "inline_simple";
        let src = r#"
            inline init() {}

            inline simple() {
                add $1 $2;
            }

            fn main() {
                #init();
                #simple();
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0000000000100001u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn inline_args() {
        let filename = "inline_args";
        let src = r#"
            inline init() {}
            inline simple(imm) {
                addi $1 imm;
            }

            fn main() {
                #init();
                #simple(5);
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0001000001010001u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn inline_reg() {
        let filename = "inline_args";
        let src = r#"
            inline init() {}
            inline simple($dest, imm) {
                addi $dest imm;
            }

            fn main() {
                #init();
                #simple($1, 5);
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0001000001010001u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn inline_out() {
        let filename = "inline_args";
        let src = r#"
            inline init() {}

            inline simple(imm) -> $dest {
                addi $dest imm;
            }

            fn main() {
                #init();
                set $1 = #simple(5);
                nop;
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0001000001010001u16, 0b0000111000000000u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn inline_multiple() {
        let filename = "inline_multiple";
        let src = r#"
            inline init() {}

            inline simple(imm) -> ($dest, $dest2) {
                addi $dest imm;
                addi $dest2 imm;
            }

            fn main() {
                #init();
                set ($1, $2) = #simple(5);
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0001000001010001u16, 0b0001000001010010u16];
        assert_eq!(code, expected);
    }

    #[test]
    fn simple_functioncall() {
        let filename = "simple_functioncall";
        let src = r#"
            const tmp = 14;
            const val_reg = 1;

            inline init() {
                // Initialize stack pointer
                xor $sp $sp;
                addi $sp 0xFF;
            }

            // ----------
            // Used by compiler. No need to call manually;
            inline stack_push_address($sp, address) {
                xor $tmp $tmp;
                addi $tmp address;
                subi $sp 1;
                stor $sp $tmp;
            }

            inline jump_address(address) {
                xor $tmp $tmp;
                addi $tmp address;
                jmpa $tmp;
            }
            // ----------

            fn easy($val_reg) {
                addi $val_reg 1;
            }

            fn main() {
                addi $val_reg 2;
                @easy($4);
            }
        "#;
        let code: Vec<_> = assemble(filename.to_string(), src.to_string())
            .unwrap()
            .into_iter()
            .map(u16::from)
            .collect();
        let expected = vec![0b0001000001010001u16, 0b0001000001010010u16];
        assert_eq!(code, expected);
    }
}
