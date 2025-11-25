use std::collections::HashMap;

use anyhow::Result;
use indexmap::IndexMap;

use crate::asm::{
    Error, Spanned,
    eval::{
        action::{ActionContext, ActionResult, eval_action, eval_action_inline},
        data::{EvalFields, EvalType},
    },
    param::Parameters,
    parser::{Action, ArgumentExpr, BinaryOp, Function, Inline, NumExpr, Value, ValueDepends},
    symbols::{MachineCode, SymbolTable},
};

pub fn eval_num_expr<'src>(
    expr: &Spanned<NumExpr<'src>>,
    variables: &HashMap<&'src str, Value>,
    fields: &EvalFields<'src>,
) -> Result<Value, Error> {
    match &expr.0 {
        NumExpr::Error => unreachable!(),
        NumExpr::Value(val) => Ok(val.clone()),
        NumExpr::Binary(x, op, y) => {
            let valx = eval_num_expr(x, variables, fields)?;
            let valy = eval_num_expr(y, variables, fields)?;
            let depends = Value::precedence(&valx.depends, &valy.depends);
            let numx = valx.num(x.1)?;
            let numy = valy.num(y.1)?;
            let num = match op {
                BinaryOp::Add => numx + numy,
                BinaryOp::Sub => numx - numy,
                BinaryOp::Div => numx / numy,
                BinaryOp::Mul => numx * numy,
                BinaryOp::Mod => numx % numy,
                BinaryOp::Lsh => numx << numy,
                BinaryOp::Rsh => numx >> numy,
                BinaryOp::And => numx & numy,
                BinaryOp::Or => numx | numy,
                BinaryOp::Pow => {
                    let Ok(numy_real) = numy.try_into() else {
                        return Err(Error {
                            msg: format!(
                                "When using power, number must not be above 2^32. Got {numy}"
                            ),
                            span: y.1,
                        });
                    };
                    numx.pow(numy_real)
                }
            };
            Ok(Value { depends, num })
        }
        NumExpr::Neg(x) => {
            let val = eval_num_expr(x, variables, fields)?;
            Ok(Value {
                depends: val.depends.clone(),
                num: -val.num(x.1)?,
            })
        }
        NumExpr::Variable(var) => {
            if let Some(value) = fields.table.symbols.get(var) {
                // if value.tag == IdentifierType::Function {
                //     return Err(Error {
                //         span: expr.1,
                //         msg: format!("Variable '{}' is a function, cannot use as a value", var),
                //     });
                // }
                let num = value.location.unwrap_or(0) as i64;
                Ok(Value {
                    num,
                    depends: ValueDepends::Memory,
                })
            } else if let Some(value) = variables.get(var) {
                Ok(value.clone())
            } else if let Some(value) = fields.const_variables.get(var) {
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

pub fn eval_consts<'src>(
    consts: &IndexMap<&'src str, Spanned<NumExpr<'src>>>,
    parameters: &Parameters,
) -> Result<HashMap<&'src str, Value>, Error> {
    let mut const_variables = HashMap::new();

    // Put in stack pointer
    const_variables.insert(
        "sp",
        Value {
            num: parameters.stack_reg as i64,
            depends: ValueDepends::Normal,
        },
    );

    let variables = HashMap::new();
    for (name, expr) in consts {
        let fields = EvalFields {
            parameters: &Parameters::default(),
            table: &SymbolTable::empty(),
            const_variables: &const_variables,
            context: EvalType::Final,
            inline_functions: &IndexMap::new(),
            functions: &HashMap::new(),
        };
        const_variables.insert(*name, eval_num_expr(expr, &variables, &fields)?);
    }
    Ok(const_variables)
}

pub fn eval_function<'src>(
    func: &Function<'src>,
    name: Option<&'src str>,
    symbols: &SymbolTable,
    consts: &IndexMap<&'src str, Spanned<NumExpr<'src>>>,
    context: EvalType,
    inline_functions: &'src IndexMap<&'src str, Inline<'src>>,
    functions: &'src HashMap<&'src str, Function<'src>>,
) -> Result<Vec<MachineCode>, Error> {
    let parameters = Parameters::default();
    let const_variables = eval_consts(consts, &parameters)?;
    let fields = EvalFields {
        parameters: &parameters,
        table: symbols,
        const_variables: &const_variables,
        context,
        inline_functions,
        functions,
    };

    let main = Some("main") == name;
    let mut called_init = false;

    let mut current_address = name
        .map(|n| symbols.symbols.get(n).unwrap().location.unwrap_or(0))
        .unwrap_or(0);

    let mut results = ActionResult::empty();
    let mut variables = HashMap::new();

    let mut ctx = ActionContext {
        fields,
        variables,
        current_address,
    };

    // Loop through all actions and evaluate, adding in proper values into the scope
    for spanned_action in &func.body {
        called_init = main
            && (called_init
                || match spanned_action.0 {
                    Action::Inline { name, .. } => name.0 == "init",
                    _ => false,
                });

        let evaluated = eval_action(spanned_action, &ctx)?;
        current_address += evaluated.code_len();

        variables = evaluated.append_variables(&ctx.variables);

        // Update context
        ctx.current_address = current_address;
        ctx.variables = variables;

        results.merge(evaluated);
    }

    if main && !called_init {
        return Err(Error {
            span: func.span,
            msg: "'main' function requires call to inline function 'init'".to_string(),
        });
    }

    if !main {
        // We need to return
        if !ctx.fields.inline_functions.contains_key("__jump_stack") {
            return Err(Error {
                msg: "When using function calls, inline function '__jump_stack($sp)' required"
                    .to_string(),
                span: func.span,
            });
        }
        let stack_reg = parameters.stack_reg;

        let ctx = ActionContext {
            fields: ctx.fields,
            variables: HashMap::new(),
            current_address,
        };

        let jump_back = eval_action_inline(
            &("__jump_stack", func.span),
            func.span,
            &[ArgumentExpr::Reg((
                NumExpr::Value(Value::normal(stack_reg.into())),
                func.span,
            ))],
            &Vec::new(),
            &ctx,
        )?;

        results.merge(jump_back);
    }
    Ok(results
        .instructions
        .map(|i| {
            i.into_iter()
                .map(|c| c.with_context(name.unwrap_or("<anonymous>").to_string()))
                .collect()
        })
        .unwrap_or_default())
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

        assert_eq!(machine, vec![0b0000000001000011u16])
    }

    #[test]
    fn test_rtype_expr() {
        let filename = "test_rtype";
        let src = "add $(2 + 1) $4;";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![0b0000000001000011u16])
    }

    #[test]
    fn test_rtype_expr2() {
        let filename = "test_rtype";
        let src = "add $(2 + 1) $(2 * (1 + 2));";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![0b0000000001100011u16])
    }

    #[test]
    fn test_itype() {
        let filename = "test_itype";
        let src = "addi $3 4;";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![0b0001000001000011u16])
    }

    #[test]
    fn test_itype_negative() {
        let filename = "test_itype";
        let src = "addi $3 -1;";

        let machine = eval_action_simple(filename, src);

        assert_eq!(machine, vec![0b0001111111110011u16])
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
    fn simple_expression_lshift() {
        assert_eq!(
            eval_expr_simple("test expression", "1 << 2"),
            Value::normal(4)
        )
    }

    #[test]
    fn simple_expression_pow() {
        assert_eq!(
            eval_expr_simple("test expression", "2 ^ 4 - 1"),
            Value::normal(15)
        )
    }

    #[test]
    fn simple_expression_and() {
        assert_eq!(
            eval_expr_simple("test expression", "0b10101010 & 0xF"),
            Value::normal(0b1010)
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

    fn eval_action_simple(name: &'static str, src: &'static str) -> Vec<u16> {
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

        let fields = EvalFields {
            parameters: &Parameters::default(),
            table: &SymbolTable::empty(),
            const_variables: &HashMap::new(),
            context: EvalType::Final,
            inline_functions: &IndexMap::new(),
            functions: &HashMap::new(),
        };

        let expr = spanned_expr.unwrap();
        let ctx = ActionContext {
            fields,
            current_address: 0,
            variables: HashMap::new(),
        };
        expr.iter()
            .flat_map(|a| eval_action(a, &ctx).unwrap().instructions.unwrap())
            .map(u16::from)
            .collect::<Vec<u16>>()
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
        let fields = EvalFields {
            parameters: &Parameters::default(),
            table: &SymbolTable::empty(),
            const_variables: &HashMap::new(),
            context: EvalType::Final,
            inline_functions: &IndexMap::new(),
            functions: &HashMap::new(),
        };
        eval_num_expr(&expr, &HashMap::new(), &fields).unwrap()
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
