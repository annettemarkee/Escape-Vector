use std::collections::HashMap;

use anyhow::Result;
use indexmap::IndexMap;

use crate::{
    asm::{
        Error, Spanned,
        parser::{Action, BinaryOp, Function, NumExpr, Value, ValueDepends},
        symbols::{IdentifierType, MachineCode, SymbolTable},
    },
    instructions::{IInstruction, RInstruction},
};

#[derive(Clone, Debug, PartialEq)]
pub(super) enum EvalContext {
    Final,
    Sizing,
}

pub(super) fn eval_num_expr<'src>(
    expr: &Spanned<NumExpr<'src>>,
    table: &SymbolTable,
    variables: &HashMap<&'src str, Value>,
) -> Result<Value, Error> {
    match &expr.0 {
        NumExpr::Error => unreachable!(),
        NumExpr::Value(val) => Ok(val.clone()),
        NumExpr::Binary(x, op, y) => {
            let valx = eval_num_expr(x, table, variables)?;
            let valy = eval_num_expr(y, table, variables)?;
            let depends = Value::precedence(&valx.depends, &valy.depends);
            let numx = valx.num(x.1)?;
            let numy = valy.num(y.1)?;
            let num = match op {
                BinaryOp::Add => numx + numy,
                BinaryOp::Sub => numx - numy,
                BinaryOp::Div => numx / numy,
                BinaryOp::Mul => numx * numy,
                BinaryOp::Mod => numx % numy,
            };
            Ok(Value { depends, num })
        }
        NumExpr::Neg(x) => {
            let val = eval_num_expr(x, table, variables)?;
            Ok(Value {
                depends: val.depends.clone(),
                num: -val.num(x.1)?,
            })
        }
        NumExpr::Variable(var) => {
            if let Some(value) = table.symbols.get(var) {
                if value.tag == IdentifierType::Function {
                    return Err(Error {
                        span: expr.1,
                        msg: format!("Variable '{}' is a function, cannot use as a value", var),
                    });
                }
                let num = value.location.unwrap_or(0) as i64;
                Ok(Value {
                    num,
                    depends: ValueDepends::Memory,
                })
            } else if let Some(value) = variables.get(var) {
                Ok(value.clone())
            } else {
                Err(Error {
                    span: expr.1,
                    msg: format!("Variable '{}' does not exist", var),
                })
            }
        }
    }
}

fn eval_action<'src>(
    action: &Spanned<Action<'src>>,
    table: &SymbolTable,
    variables: &mut HashMap<&'src str, Value>,
    context: EvalContext,
) -> Result<Vec<MachineCode>, Error> {
    let mut instrs: Vec<MachineCode> = vec![];
    match &action.0 {
        Action::Error => unreachable!(),
        Action::Let {
            variable,
            expression,
        } => {
            if table.symbols.contains_key(variable.0) {
                return Err(Error {
                    span: variable.1,
                    msg: format!(
                        "Variable '{}' cannot shadow a top-level variable",
                        variable.0
                    ),
                });
            }
            // TODO: verify shadowing works as expected
            let evalled = eval_num_expr(expression, table, variables)?;
            variables.insert(variable.0, evalled);
        }
        Action::RInstr { instr, dest, src } => {
            let num_dest = eval_num_expr(dest, table, variables)?.num(dest.1)?;
            let num_src = eval_num_expr(src, table, variables)?.num(src.1)?;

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
            let num_dest = eval_num_expr(dest, table, variables)?.num(dest.1)?;
            let num_imm = eval_num_expr(imm, table, variables)?.num(imm.1)?;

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

pub(super) fn eval_function<'src>(
    func: &Function<'src>,
    symbols: &SymbolTable,
    consts: &IndexMap<&'src str, Spanned<NumExpr<'src>>>,
    context: EvalContext,
) -> Result<Vec<MachineCode>, Error> {
    let mut code = Vec::new();
    let mut variables = HashMap::new();
    for (name, expr) in consts {
        variables.insert(*name, eval_num_expr(expr, symbols, &variables)?);
    }
    for spanned_action in &func.body {
        let mut evaluated = eval_action(spanned_action, symbols, &mut variables, context.clone())?;
        code.append(&mut evaluated);
    }
    Ok(code)
}

#[cfg(test)]
mod tests {
    use ariadne::{Color, Label, Report, ReportKind, sources};
    use chumsky::{Parser, error::Rich, input::Input};

    use crate::asm::{
        lexer::{Token, lexer},
        parser::{action_parser, num_expr_parser},
    };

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
        assert_eq!(
            eval_expr_simple("test expression", "1 + 2"),
            Value::normal(3)
        )
    }

    #[test]
    fn simple_expression_nested() {
        assert_eq!(
            eval_expr_simple("test expression", "2 * (2 + 3)"),
            Value::normal(10)
        )
    }

    #[test]
    fn simple_expression_negative() {
        assert_eq!(eval_expr_simple("test expression", "-2"), Value::normal(-2))
    }

    #[test]
    fn simple_expression_negative_expr() {
        assert_eq!(
            eval_expr_simple("test expression", "-(2 + 1)"),
            Value::normal(-3)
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
            .map(|a| {
                eval_action(
                    a,
                    &SymbolTable::empty(),
                    &mut HashMap::new(),
                    EvalContext::Final,
                )
            })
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
        eval_num_expr(&expr, &SymbolTable::empty(), &HashMap::new()).unwrap()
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
