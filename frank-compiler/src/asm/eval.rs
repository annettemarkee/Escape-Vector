use core::fmt;
use std::collections::HashMap;

use anyhow::Result;
use ariadne::{Color, Label, Report, ReportKind, Source, sources};
use chumsky::{
    extra::Err,
    input::{Emitter, ValueInput},
    prelude::*,
    text::Char,
};

use crate::{
    asm::{
        Error, Spanned,
        lexer::{InstrType, Token, lexer},
        parser::{Action, BinaryOp, NumExpr, Top, Value, action_parser},
    },
    instructions::{IInstruction, RInstruction},
};

#[derive(Clone, Debug, PartialEq)]
pub struct MachineCode(u16);

impl From<MachineCode> for u16 {
    fn from(value: MachineCode) -> Self {
        value.0
    }
}

fn eval_num_expr(expr: &Spanned<NumExpr>) -> Result<Value, Error> {
    Ok(match &expr.0 {
        NumExpr::Value(val) => val.clone(),
        NumExpr::Binary(x, BinaryOp::Add, y) => {
            Value::Num(eval_num_expr(x)?.num(x.1)? + eval_num_expr(y)?.num(y.1)?)
        }
        NumExpr::Binary(x, BinaryOp::Sub, y) => {
            Value::Num(eval_num_expr(x)?.num(x.1)? - eval_num_expr(y)?.num(y.1)?)
        }
        NumExpr::Binary(x, BinaryOp::Mul, y) => {
            Value::Num(eval_num_expr(x)?.num(x.1)? * eval_num_expr(y)?.num(y.1)?)
        }
        NumExpr::Binary(x, BinaryOp::Div, y) => {
            Value::Num(eval_num_expr(x)?.num(x.1)? / eval_num_expr(y)?.num(y.1)?)
        }
        NumExpr::Binary(x, BinaryOp::Mod, y) => {
            Value::Num(eval_num_expr(x)?.num(x.1)? % eval_num_expr(y)?.num(y.1)?)
        }
        NumExpr::Neg(x) => Value::Num(-eval_num_expr(x)?.num(x.1)?),
    })
}

fn eval_action(action: &Spanned<Action<'_>>) -> Result<Vec<MachineCode>, Error> {
    let mut instrs: Vec<MachineCode> = vec![];
    match &action.0 {
        Action::RInstr { instr, dest, src } => {
            let num_dest = eval_num_expr(dest)?.num(dest.1)?;
            let num_src = eval_num_expr(src)?.num(src.1)?;

            if !(0..=15).contains(&num_dest) {
                return Err(Error {
                    msg: format!(
                        "Register must be between 0 and 15, but got '{num_dest}'. Hint: `'{num_dest}' % 16`"
                    ),
                    span: dest.1,
                });
            }

            if !(0..=15).contains(&num_src) {
                return Err(Error {
                    msg: format!(
                        "Register must be between 0 and 15, but got '{num_src}'. Hint: `'{num_src}' % 16`"
                    ),
                    span: src.1,
                });
            }

            // [opcode 8] [src 4] [dest 4]
            // TODO: add message that this should never panic
            let instruction = RInstruction::try_from(*instr).unwrap();
            let opcode = instruction.opcode() as u16;

            let binary_instruction =
                (opcode << 8) | (((num_src as u16) & 0xF) << 4) | ((num_dest & 0xF) as u16);
            instrs.push(MachineCode(binary_instruction));
        }
        Action::IInstr { instr, dest, imm } => {
            let num_dest = eval_num_expr(dest)?.num(dest.1)?;
            let num_imm = eval_num_expr(imm)?.num(imm.1)?;

            // [opcode 4] [imm 8] [dest]
            if !(0..=15).contains(&num_dest) {
                return Err(Error {
                    msg: format!(
                        "Register must be between 0 and 15, but got '{num_dest}'. Hint: `'{num_dest}' % 16`"
                    ),
                    span: dest.1,
                });
            }

            if !(-2i64.pow(15)..=(2i64.pow(15) - 1)).contains(&num_imm) {
                return Err(Error {
                    msg: format!(
                        "Immediate must be between -2^15 and (2^15 - 1), but got '{num_imm}'."
                    ),
                    span: imm.1,
                });
            }

            // TODO: add message that this should never panic
            let instruction = IInstruction::try_from(*instr).unwrap();
            let opcode = instruction.opcode() as u16;

            let binary_instruction =
                (opcode << 12) | (((num_imm as u16) & 0xFF) << 4) | ((num_dest as u16) & 0xF);
            instrs.push(MachineCode(binary_instruction));
        }
    }
    Ok(instrs)
}

fn eval_top(top: Top<'_>) {}

pub fn assemble(filename: String, src: String) -> Option<Vec<MachineCode>> {
    let lex = lexer();

    let (tokens, mut errs) = lex.parse(&src).into_output_errors();

    let (parse_errs, code) = if let Some(tokens) = &tokens {
        let (ast, parse_errs) = action_parser()
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();
        if let Some(res) = ast.filter(|_| parse_errs.len() + errs.len() == 0) {
            let code: Vec<_> = res
                .iter()
                .map(|a| eval_action(a))
                .collect::<Result<Vec<_>, Error>>()
                .unwrap()
                .into_iter()
                .flatten()
                .collect::<Vec<MachineCode>>();
            (parse_errs, Some(code))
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

#[cfg(test)]
mod tests {
    use ariadne::sources;

    use crate::asm::parser::num_expr_parser;

    use super::*;

    #[test]
    fn test_rtype() {
        let filename = "test_rtype";
        let src = "add $3 $4;";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![MachineCode(0b0000000001000011u16)])
    }

    #[test]
    fn test_rtype_expr() {
        let filename = "test_rtype";
        let src = "add $(2 + 1) $4;";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![MachineCode(0b0000000001000011u16)])
    }

    #[test]
    fn test_rtype_expr2() {
        let filename = "test_rtype";
        let src = "add $(2 + 1) $(2 * (1 + 2));";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![MachineCode(0b0000000001100011u16)])
    }

    #[test]
    fn test_itype() {
        let filename = "test_itype";
        let src = "addi $3 4;";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![MachineCode(0b0001000001000011u16)])
    }

    #[test]
    fn test_itype_negative() {
        let filename = "test_itype";
        let src = "addi $3 -1;";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![MachineCode(0b0001111111110011u16)])
    }

    #[test]
    fn simple_expression_parse() {
        assert_eq!(eval_expr_simple("test expression", "1 + 2"), Value::Num(3))
    }

    #[test]
    fn simple_expression_nested() {
        assert_eq!(
            eval_expr_simple("test expression", "2 * (2 + 3)"),
            Value::Num(10)
        )
    }

    #[test]
    fn simple_expression_negative() {
        assert_eq!(eval_expr_simple("test expression", "-2"), Value::Num(-2))
    }

    #[test]
    fn simple_expression_negative_expr() {
        assert_eq!(
            eval_expr_simple("test expression", "-(2 + 1)"),
            Value::Num(-3)
        )
    }

    fn eval_action_simple(name: &'static str, src: &'static str) -> Vec<MachineCode> {
        let lex = lexer();

        let tokens = lex.parse(src).into_output().unwrap();

        let act = action_parser();
        let (spanned_expr, parse_errs) = act
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        build_report(src, name, parse_errs);

        let expr = spanned_expr.unwrap();
        expr.iter()
            .map(|a| eval_action(a))
            .collect::<Result<Vec<_>, Error>>()
            .unwrap()
            .into_iter()
            .flatten()
            .collect::<Vec<MachineCode>>()
    }

    fn eval_expr_simple(name: &'static str, src: &'static str) -> Value {
        let lex = lexer();

        let tokens = lex.parse(src).into_output().unwrap();

        let numexp = num_expr_parser();
        let (spanned_expr, parse_errs) = numexp
            .parse(
                tokens
                    .as_slice()
                    .map((src.len()..src.len()).into(), |(t, s)| (t, s)),
            )
            .into_output_errors();

        build_report(src, name, parse_errs);

        let expr = spanned_expr.unwrap();
        eval_num_expr(&expr).unwrap()
    }

    fn build_report(
        src: &'static str,
        filename: &'static str,
        parse_errs: Vec<Rich<'_, Token<'_>>>,
    ) {
        parse_errs
            .into_iter()
            .map(|e| e.map_token(|tok| tok.to_string()))
            .for_each(|e| {
                Report::build(ReportKind::Error, (filename, e.span().into_range()))
                    .with_config(ariadne::Config::new().with_index_type(ariadne::IndexType::Byte))
                    .with_message(e.to_string())
                    .with_label(
                        Label::new((filename, e.span().into_range()))
                            .with_message(e.reason().to_string())
                            .with_color(Color::Red),
                    )
                    .with_labels(e.contexts().map(|(label, span)| {
                        Label::new((filename, span.into_range()))
                            .with_message(format!("while parsing this {label}"))
                            .with_color(Color::Yellow)
                    }))
                    .finish()
                    .print(sources([(filename, src)]))
                    .unwrap()
            });
    }
}
