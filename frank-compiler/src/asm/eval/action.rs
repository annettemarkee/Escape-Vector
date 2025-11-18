use std::collections::HashMap;

use crate::{
    asm::{
        Error, Span, Spanned,
        eval::{
            control::{
                eval_action_compile_if, eval_action_loop, eval_action_runtime_if, eval_action_while,
            },
            data::EvalFields,
            eval_num_expr,
        },
        parser::{Action, Argument, ArgumentExpr, NumExpr, Value},
        symbols::MachineCode,
    },
    instructions::{IInstruction, NInstruction, RInstruction, SInstruction},
};

pub struct ActionContext<'src> {
    pub fields: EvalFields<'src>,
    pub current_address: usize,
    pub variables: HashMap<&'src str, Value>,
}

pub struct ActionResult<'src> {
    pub modified_regs: Option<Vec<u8>>,
    pub variables: Option<HashMap<&'src str, Value>>,
    pub instructions: Option<Vec<MachineCode>>,
}

impl<'src> ActionResult<'src> {
    pub fn code_len(&self) -> usize {
        self.instructions.as_ref().map(|c| c.len()).unwrap_or(0)
    }

    pub fn empty() -> Self {
        ActionResult {
            modified_regs: None,
            variables: None,
            instructions: None,
        }
    }

    pub fn take_append_variables<'a>(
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

    pub fn append_variables<'a>(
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

    pub fn merge<'a>(&'a mut self, mut res: ActionResult<'src>) {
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

    pub fn merge_all<I>(results: I) -> Self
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

pub fn helper_eval_inline<'src>(
    name: Spanned<&'src str>,
    args: Vec<ArgumentExpr<'src>>,
    ctx: &ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    eval_action(
        &(
            Action::Inline {
                name,
                args,
                out: Vec::new(),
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

pub fn eval_action_inline<'src, 'a>(
    name: &Spanned<&'src str>,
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

    let mut result = eval_block(&inline.body, ctx, Some(inline_variables))?;
    // Clear variables from result
    result.variables.take();
    Ok(result)
}

fn eval_action_let<'src, 'a>(
    name: &'a Spanned<&'src str>,
    expression: &'a Spanned<NumExpr<'src>>,
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    if ctx.fields.table.symbols.contains_key(name.0) {
        return Err(Error {
            span: name.1,
            msg: format!("Variable '{}' cannot shadow a top-level variable", name.0),
        });
    }
    let evalled = eval_num_expr(expression, &ctx.variables, &ctx.fields)?;
    let mut vars = HashMap::new();
    vars.insert(name.0, evalled);
    Ok(ActionResult {
        variables: Some(vars),
        modified_regs: None,
        instructions: None,
    })
}

fn eval_action_ninstr<'src>(instr: &str) -> Result<ActionResult<'src>, Error> {
    let instruction = NInstruction::try_from(instr).unwrap();
    let opcode = instruction.opcode();
    // Instruction is just the opcode
    let code = MachineCode::new(opcode, format!("n-instr: {}", instr));
    Ok(ActionResult {
        modified_regs: None,
        variables: None,
        instructions: Some(vec![code]),
    })
}

fn eval_action_rinstr<'src, 'a>(
    instr: &'a str,
    dest: &'a Spanned<NumExpr<'src>>,
    src: &'a Spanned<NumExpr<'src>>,
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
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
    let instruction = RInstruction::try_from(instr).unwrap();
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

fn eval_action_sinstr<'src, 'a>(
    instr: &'a str,
    src: &'a Spanned<NumExpr<'src>>,
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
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
    let instruction = SInstruction::try_from(instr).unwrap();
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

fn eval_action_iinstr<'src, 'a>(
    instr: &'a str,
    dest: &'a Spanned<NumExpr<'src>>,
    imm: &'a Spanned<NumExpr<'src>>,
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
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

    let instruction = IInstruction::try_from(instr).unwrap();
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

pub fn eval_block<'src, 'a>(
    actions: &'a [Spanned<Action<'src>>],
    ctx: &'a ActionContext<'src>,
    variables: Option<HashMap<&'src str, Value>>,
) -> Result<ActionResult<'src>, Error> {
    let mut final_result = ActionResult::empty();

    let mut new_context = ActionContext {
        fields: ctx.fields.clone(),
        current_address: ctx.current_address,
        variables: variables.unwrap_or_else(|| ctx.variables.clone()),
    };

    for action in actions {
        let action = eval_action(action, &new_context)?;

        new_context = ActionContext {
            fields: new_context.fields,
            current_address: new_context.current_address + action.code_len(),
            variables: action.append_variables(&new_context.variables),
        };

        final_result.merge(action);
    }

    Ok(final_result)
}

pub fn eval_action<'src, 'a>(
    action: &'a Spanned<Action<'src>>,
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    match &action.0 {
        Action::Error => unreachable!(),
        Action::Function { name, args } => Ok(eval_action_function(name, action.1, args, ctx)?),
        Action::Inline { name, args, out } => eval_action_inline(name, action.1, args, out, ctx),
        Action::NInstr { instr } => eval_action_ninstr(instr),
        Action::RInstr { instr, dest, src } => eval_action_rinstr(instr, dest, src, ctx),
        Action::SInstr { instr, src } => eval_action_sinstr(instr, src, ctx),
        Action::IInstr { instr, dest, imm } => eval_action_iinstr(instr, dest, imm, ctx),
        Action::Let {
            variable,
            expression,
        } => eval_action_let(variable, expression, ctx),
        Action::RuntimeIf {
            lhs,
            rhs,
            op,
            true_body,
            else_body,
        } => eval_action_runtime_if(
            lhs,
            rhs,
            op.clone(),
            lhs.span(), // TODO: do I need a good span?
            true_body,
            else_body,
            ctx,
        ),
        Action::CompileIf {
            lhs,
            rhs,
            op,
            true_body,
            else_body,
        } => eval_action_compile_if(lhs, rhs, op.clone(), true_body, else_body, ctx),
        Action::While {
            lhs,
            rhs,
            op,
            actions,
        } => eval_action_while(
            lhs,
            rhs,
            op.clone(),
            lhs.span(), // TODO: do I need a good span?
            actions,
            ctx,
        ),
        Action::Loop { actions, span } => eval_action_loop(*span, actions, ctx),
    }
}
