use std::collections::HashMap;

use anyhow::Result;
use indexmap::IndexMap;

use crate::{
    asm::{
        Error, Span, Spanned,
        param::Parameters,
        parser::{
            Action, Argument, ArgumentExpr, BinaryOp, Function, Inline, NumExpr, Value,
            ValueDepends,
        },
        symbols::{MachineCode, SymbolTable},
    },
    instructions::{IInstruction, NInstruction, RInstruction, SInstruction},
};

#[derive(Clone, Debug, PartialEq)]
pub(super) enum EvalType {
    Final,
    Sizing,
}

pub(super) fn eval_num_expr<'src>(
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

#[derive(Clone)]
pub(super) struct EvalFields<'src> {
    pub(super) parameters: &'src Parameters,
    pub(super) table: &'src SymbolTable<'src>,
    pub(super) const_variables: &'src HashMap<&'src str, Value>,
    pub(super) context: EvalType,
    pub(super) inline_functions: &'src IndexMap<&'src str, Inline<'src>>,
    pub(super) functions: &'src HashMap<&'src str, Function<'src>>,
}

struct ActionContext<'src> {
    fields: EvalFields<'src>,
    current_address: usize,
    variables: HashMap<&'src str, Value>,
}

struct ActionResult<'src> {
    modified_regs: Option<Vec<u8>>,
    variables: Option<HashMap<&'src str, Value>>,
    instructions: Option<Vec<MachineCode>>,
}

impl<'src> ActionResult<'src> {
    fn code_len<'a>(&'a self) -> usize {
        self.instructions.as_ref().map(|c| c.len()).unwrap_or(0)
    }

    fn empty() -> Self {
        ActionResult {
            modified_regs: None,
            variables: None,
            instructions: None,
        }
    }

    fn take_append_variables<'a>(
        &'a mut self,
        old_variables: &'a HashMap<&'src str, Value>,
    ) -> HashMap<&'src str, Value> {
        let mut vars = self.variables.take().unwrap_or_default();
        for (k, v) in old_variables {
            // Want to give priority to the new variables
            vars.entry(k).or_insert(v.clone());
        }
        vars
    }

    fn append_variables<'a>(
        &'a self,
        old_variables: &'a HashMap<&'src str, Value>,
    ) -> HashMap<&'src str, Value> {
        let mut vars = self.variables.clone().unwrap_or_default();
        for (k, v) in old_variables {
            // Want to give priority to the new variables
            vars.entry(k).or_insert(v.clone());
        }
        vars
    }

    fn merge<'a>(&'a mut self, mut res: ActionResult<'src>) {
        if let Some(regs) = res.modified_regs.take() {
            self.modified_regs.get_or_insert_with(Vec::new).extend(regs);
        }

        if let Some(vars) = res.variables.take() {
            self.variables.get_or_insert_with(HashMap::new).extend(vars);
        }

        if let Some(instrs) = res.instructions.take() {
            self.instructions
                .get_or_insert_with(Vec::new)
                .extend(instrs);
        }
    }

    fn merge_all<I>(results: I) -> Self
    where
        I: IntoIterator<Item = ActionResult<'src>>,
    {
        let mut accumulator = ActionResult {
            modified_regs: None,
            variables: None,
            instructions: None,
        };

        for mut res in results {
            if let Some(regs) = res.modified_regs.take() {
                accumulator
                    .modified_regs
                    .get_or_insert_with(Vec::new)
                    .extend(regs);
            }

            if let Some(vars) = res.variables.take() {
                accumulator
                    .variables
                    .get_or_insert_with(HashMap::new)
                    .extend(vars);
            }

            if let Some(instrs) = res.instructions.take() {
                accumulator
                    .instructions
                    .get_or_insert_with(Vec::new)
                    .extend(instrs);
            }
        }

        accumulator
    }
}

fn helper_eval_inline<'src>(
    name: Spanned<&'src str>,
    args: Vec<ArgumentExpr<'src>>,
    ctx: &ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    eval_action(
        &(
            Action::Inline {
                name,
                args,
                outs: Vec::new(),
            },
            name.1,
        ),
        ctx,
    )
}

fn eval_action_function<'src, 'a>(
    name: &'a Spanned<&'src str>,
    action_span: Span,
    args: &'a [ArgumentExpr<'src>],
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    // Function goes:
    // <prologue stack pushing>
    // push return to stack
    // jump to function
    // <pop off saved stuff on stack>
    let stack_reg = ctx.fields.parameters.stack_reg;
    let push_name = "__push_addr";
    let jump_name = "__jump_addr";

    let function_symbol = ctx.fields.table.symbols.get(name.0);

    let Some(function_val) = function_symbol else {
        return Err(Error {
            span: name.1,
            msg: format!("Function '{}' does not exist", name.0),
        });
    };

    let function_def = ctx.fields.functions.get(name.0).unwrap();

    if args.len() != function_def.args.len() {
        return Err(Error {
            span: action_span,
            msg: format!(
                "Incorrect number of arguments. Expected {} inputs, got {}.",
                function_def.args.len(),
                args.len()
            ),
        });
    }

    // Check argument values
    for (i, arg) in args.iter().enumerate() {
        match arg {
            ArgumentExpr::Num(e) => {
                return Err(Error {
                    msg: "Function arguments have to be registers".to_string(),
                    span: e.1,
                });
            }
            ArgumentExpr::Reg(e) => {
                let target = eval_num_expr(e, &ctx.variables, &ctx.fields)?.num(e.1)?;
                let defined_arg = function_def.args.get(i).unwrap();
                let defined = eval_num_expr(defined_arg.expr(), &HashMap::new(), &ctx.fields)?
                    .num(defined_arg.span())?;
                if target != defined {
                    return Err(Error {
                        msg: format!(
                            "Registers must be the same, got {}, expected {}",
                            target, defined
                        ),
                        span: e.1,
                    });
                }
            }
        }
    }

    let function_address = function_val.location.unwrap_or(0);

    if !ctx.fields.inline_functions.contains_key(push_name) {
        return Err(Error {
            msg: format!(
                "When using function calls, inline function '{push_name}($sp, address)' required"
            ),
            span: name.1,
        });
    }
    if !ctx.fields.inline_functions.contains_key(jump_name) {
        return Err(Error {
            msg: format!(
                "When using function calls, inline function '{jump_name}(address)' required"
            ),
            span: name.1,
        });
    }

    let push_size = helper_eval_inline(
        (push_name, name.1),
        vec![
            ArgumentExpr::Reg((NumExpr::Value(Value::normal(stack_reg.into())), name.1)),
            ArgumentExpr::Num((NumExpr::Value(Value::memory(0)), name.1)),
        ],
        ctx,
    )?
    .code_len();

    let jump_address = helper_eval_inline(
        (jump_name, name.1),
        vec![ArgumentExpr::Num((
            NumExpr::Value(Value::memory(function_address as i64)),
            name.1,
        ))],
        ctx,
    )?;

    let jump_address_size = jump_address.code_len();

    let push = helper_eval_inline(
        (push_name, name.1),
        vec![
            ArgumentExpr::Reg((NumExpr::Value(Value::normal(stack_reg.into())), name.1)),
            ArgumentExpr::Num((
                NumExpr::Value(Value::memory(
                    (ctx.current_address as i64) + (push_size as i64) + (jump_address_size as i64),
                )),
                name.1,
            )),
        ],
        ctx,
    )?;

    Ok(ActionResult::merge_all([push, jump_address]))
}

fn eval_action_inline<'src, 'a>(
    name: &'a Spanned<&'src str>,
    action_span: Span,
    args: &'a [ArgumentExpr<'src>],
    out: &'a [ArgumentExpr<'src>],
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    let Some(inline) = ctx.fields.inline_functions.get(name.0) else {
        return Err(Error {
            span: name.1,
            msg: format!("Inline function '{}' does not exist", name.0),
        });
    };

    // Check arguments
    if inline.args.len() != args.len() {
        return Err(Error {
            span: action_span,
            msg: format!(
                "Incorrect number of arguments. Expected {} inputs, got {}.",
                inline.args.len(),
                args.len()
            ),
        });
    }

    if inline.out.len() != out.len() {
        return Err(Error {
            span: action_span,
            msg: format!(
                "Incorrect number of return arguments. Expected {} outputs, got {}.",
                inline.out.len(),
                out.len()
            ),
        });
    }

    let mut inline_variables = HashMap::new();

    // Exchange arguments needed
    for (needed, given) in inline.args.iter().zip(args) {
        match (&needed.0, &given) {
            (Argument::Reg(arg), ArgumentExpr::Reg(expr)) => {
                inline_variables.insert(*arg, eval_num_expr(expr, &ctx.variables, &ctx.fields)?);
            }
            (Argument::Num(arg), ArgumentExpr::Num(expr)) => {
                inline_variables.insert(*arg, eval_num_expr(expr, &ctx.variables, &ctx.fields)?);
            }
            (Argument::Num(_), ArgumentExpr::Reg(_)) => {
                return Err(Error {
                            span: given.span(),
                            msg: "Argument not of correct type for inline function. Expected number, not register ($<num>).".to_string(),
                        });
            }
            (Argument::Reg(_), ArgumentExpr::Num(_)) => {
                return Err(Error {
                            span: given.span(),
                            msg: "Argument not of correct type for inline function. Expected register ($<num>), not number.".to_string(),
                        });
            }
        }
    }

    // Exchange outputs needed
    for (needed, given) in inline.out.iter().zip(out) {
        match (&needed.0, &given) {
            (Argument::Reg(arg), ArgumentExpr::Reg(expr)) => {
                inline_variables.insert(*arg, eval_num_expr(expr, &ctx.variables, &ctx.fields)?);
            }
            (Argument::Num(arg), ArgumentExpr::Num(expr)) => {
                inline_variables.insert(*arg, eval_num_expr(expr, &ctx.variables, &ctx.fields)?);
            }
            (Argument::Num(_), ArgumentExpr::Reg(_)) => {
                return Err(Error {
                            span: given.span(),
                            msg: "Argument not of correct type for inline function. Expected number, not register ($<num>).".to_string(),
                        });
            }
            (Argument::Reg(_), ArgumentExpr::Num(_)) => {
                return Err(Error {
                            span: given.span(),
                            msg: "Argument not of correct type for inline function. Expected register ($<num>), not number.".to_string(),
                        });
            }
        }
    }

    let mut result = ActionResult::empty();
    let mut new_context = ActionContext {
        fields: ctx.fields.clone(),
        current_address: ctx.current_address,
        variables: inline_variables,
    };

    for action in &inline.body {
        let action = eval_action(action, &new_context)?;

        new_context = ActionContext {
            fields: new_context.fields,
            current_address: new_context.current_address + action.code_len(),
            variables: action.append_variables(&new_context.variables),
        };

        result.merge(action);
    }

    Ok(result)
}

fn eval_action<'src, 'a>(
    action: &'a Spanned<Action<'src>>,
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    match &action.0 {
        Action::Error => unreachable!(),
        Action::Function { name, args } => Ok(eval_action_function(name, action.1, args, ctx)?),
        Action::Inline {
            name,
            args,
            outs: out,
        } => Ok(eval_action_inline(name, action.1, args, out, ctx)?),
        Action::Let {
            variable,
            expression,
        } => {
            if ctx.fields.table.symbols.contains_key(variable.0) {
                return Err(Error {
                    span: variable.1,
                    msg: format!(
                        "Variable '{}' cannot shadow a top-level variable",
                        variable.0
                    ),
                });
            }
            let evalled = eval_num_expr(expression, &ctx.variables, &ctx.fields)?;
            let mut vars = HashMap::new();
            vars.insert(variable.0, evalled);
            Ok(ActionResult {
                variables: Some(vars),
                modified_regs: None,
                instructions: None,
            })
        }
        Action::NInstr { instr } => {
            let instruction = NInstruction::try_from(*instr).unwrap();
            let opcode = instruction.opcode();
            // Instruction is just the opcode
            let code = MachineCode::new(opcode, format!("n-instr: {}", instr));
            Ok(ActionResult {
                modified_regs: None,
                variables: None,
                instructions: Some(vec![code]),
            })
        }
        Action::RInstr { instr, dest, src } => {
            let num_dest = eval_num_expr(dest, &ctx.variables, &ctx.fields)?.num(dest.1)?;
            let num_src = eval_num_expr(src, &ctx.variables, &ctx.fields)?.num(src.1)?;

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
            let instruction = RInstruction::try_from(*instr).unwrap();
            let opcode = instruction.opcode() as u16;

            let mut modified_regs = None;

            // Ignore store since it's the 1 R-instruction that doesn't modify a register
            if instruction != RInstruction::Store {
                modified_regs = Some(vec![num_dest as u8]);
            }

            let binary_instruction =
                (opcode << 8) | (((num_src as u16) & 0xF) << 4) | ((num_dest & 0xF) as u16);
            let code = MachineCode::new(
                binary_instruction,
                format!("r-instr: {} ${} ${}", instr, num_dest, num_src),
            );
            Ok(ActionResult {
                modified_regs,
                variables: None,
                instructions: Some(vec![code]),
            })
        }
        Action::SInstr { instr, src } => {
            let num_src = eval_num_expr(src, &ctx.variables, &ctx.fields)?.num(src.1)?;

            if !(0..=15).contains(&num_src) {
                return Err(Error {
                    msg: format!(
                        "Register must be between 0 and 15, but got '{num_src}'. Hint: `'{num_src}' % 16`"
                    ),
                    span: src.1,
                });
            }

            // [opcode 12] [dest 4]
            let instruction = SInstruction::try_from(*instr).unwrap();
            let opcode = instruction.opcode();

            let binary_instruction = (opcode << 4) | ((num_src & 0xF) as u16);
            let code = MachineCode::new(
                binary_instruction,
                format!("s-instr: {} ${}", instr, num_src),
            );

            Ok(ActionResult {
                modified_regs: None,
                variables: None,
                instructions: Some(vec![code]),
            })
        }
        Action::IInstr { instr, dest, imm } => {
            let num_dest = eval_num_expr(dest, &ctx.variables, &ctx.fields)?.num(dest.1)?;
            let num_imm = eval_num_expr(imm, &ctx.variables, &ctx.fields)?.num(imm.1)?;

            // [opcode 4] [imm 8] [dest]
            if !(0..=15).contains(&num_dest) {
                return Err(Error {
                    msg: format!(
                        "Register must be between 0 and 15, but got '{num_dest}'. Hint: `'{num_dest}' % 16`"
                    ),
                    span: dest.1,
                });
            }

            if !(-2i64.pow(7)..=(2i64.pow(8) - 1)).contains(&num_imm) {
                return Err(Error {
                    msg: format!(
                        "Immediate must be between -2^7 and (2^8 - 1), but got '{num_imm}'. Try using modulo."
                    ),
                    span: imm.1,
                });
            }

            let instruction = IInstruction::try_from(*instr).unwrap();
            let opcode = instruction.opcode() as u16;

            let modified_regs = Some(vec![num_dest as u8]);

            let binary_instruction =
                (opcode << 12) | (((num_imm as u16) & 0xFF) << 4) | ((num_dest as u16) & 0xF);
            let code = MachineCode::new(
                binary_instruction,
                format!("i-instr: {} ${} 0x{:x}", instr, num_dest, num_imm),
            );
            Ok(ActionResult {
                modified_regs,
                variables: None,
                instructions: Some(vec![code]),
            })
        }
    }
}

pub(super) fn eval_consts<'src>(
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

pub(super) fn eval_function<'src>(
    func: &Function<'src>,
    name: Option<&'src str>,
    symbols: &SymbolTable,
    consts: &IndexMap<&'src str, Spanned<NumExpr<'src>>>,
    context: EvalType,
    inline_functions: &'src IndexMap<&'src str, Inline<'src>>,
    functions: &'src HashMap<&'src str, Function<'src>>,
) -> Result<Vec<MachineCode>, Error> {
    let parameters = Parameters::default();
    let mut variables = HashMap::new();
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
    let mut init = false;

    let mut current_address = name
        .map(|n| symbols.symbols.get(n).unwrap().location.unwrap_or(0))
        .unwrap_or(0);

    let mut results = ActionResult::empty();

    let mut ctx = ActionContext {
        fields,
        variables,
        current_address,
    };

    for spanned_action in &func.body {
        init = main
            && (init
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
    if main && !init {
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
            .map(|a| eval_action(a, &ctx).unwrap().instructions.unwrap())
            .flatten()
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
