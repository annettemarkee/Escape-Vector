use crate::asm::{
    Error, Span, Spanned,
    eval::{
        EvalFields, EvalType,
        action::{ActionContext, ActionResult, eval_action_inline, eval_block},
        eval_num_expr,
    },
    parser::{Action, ArgumentExpr, BooleanOp, NumExpr, Value, ValueDepends},
};

#[derive(Debug, Clone, Copy)]
enum ArgumentPair {
    RegReg,
    RegImm,
}

fn get_compiler_function(argument_pair: &ArgumentPair, op: &BooleanOp) -> &'static str {
    match (op, argument_pair) {
        (BooleanOp::Equals, ArgumentPair::RegReg) => "__be",
        (BooleanOp::Equals, ArgumentPair::RegImm) => "__be_i",
        (BooleanOp::NotEquals, ArgumentPair::RegReg) => "__bne",
        (BooleanOp::NotEquals, ArgumentPair::RegImm) => "__bne_i",
        (BooleanOp::LessThan, ArgumentPair::RegReg) => "__blt",
        (BooleanOp::LessThan, ArgumentPair::RegImm) => "__blt_i",
        (BooleanOp::LessThanEquals, ArgumentPair::RegReg) => "__blte",
        (BooleanOp::LessThanEquals, ArgumentPair::RegImm) => "__blte_i",
        (BooleanOp::GreaterThan, ArgumentPair::RegReg) => "__bgt",
        (BooleanOp::GreaterThan, ArgumentPair::RegImm) => "__bgt_i",
        (BooleanOp::GreaterThanEquals, ArgumentPair::RegReg) => "__bgte",
        (BooleanOp::GreaterThanEquals, ArgumentPair::RegImm) => "__bgte_i",
        (BooleanOp::Above, ArgumentPair::RegReg) => "__ba",
        (BooleanOp::Above, ArgumentPair::RegImm) => "__ba_i",
        (BooleanOp::AboveEquals, ArgumentPair::RegReg) => "__bae",
        (BooleanOp::AboveEquals, ArgumentPair::RegImm) => "__bae_i",
        (BooleanOp::Below, ArgumentPair::RegReg) => "__bb",
        (BooleanOp::Below, ArgumentPair::RegImm) => "__bb_i",
        (BooleanOp::BelowEquals, ArgumentPair::RegReg) => "__bbe",
        (BooleanOp::BelowEquals, ArgumentPair::RegImm) => "__bbe_i",
    }
}

pub fn eval_action_compile_if<'src, 'a>(
    lhs: &'a Spanned<NumExpr<'src>>,
    rhs: &'a Spanned<NumExpr<'src>>,
    op: BooleanOp,
    true_actions: &'a [Spanned<Action<'src>>],
    else_actions: &'a [Spanned<Action<'src>>],
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    let lhs_res = eval_num_expr(lhs, &ctx.variables, &ctx.fields)?;
    let rhs_res = eval_num_expr(rhs, &ctx.variables, &ctx.fields)?;
    if lhs_res.depends == ValueDepends::Memory {
        return Err(Error {
            span: lhs.1,
            msg: "Compile-time value cannot be used in compile-time 'if' expression.".to_string(),
        });
    }
    if rhs_res.depends == ValueDepends::Memory {
        return Err(Error {
            span: lhs.1,
            msg: "Compile-time value cannot be used in compile-time 'if' expression.".to_string(),
        });
    }
    let lhs_num = lhs_res.num(lhs.1)?;
    let rhs_num = rhs_res.num(rhs.1)?;
    let condition_res = op.eval(lhs_num, rhs_num);

    if condition_res {
        if true_actions.is_empty() {
            // Doesn't expand into anything
            return Ok(ActionResult::empty());
        }

        eval_block(true_actions, ctx, None)
    } else {
        if else_actions.is_empty() {
            // Doesn't expand into anything
            return Ok(ActionResult::empty());
        }

        eval_block(else_actions, ctx, None)
    }
}

pub fn eval_action_loop<'src, 'a>(
    span: Span,
    actions: &'a [Spanned<Action<'src>>],
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    if !ctx.fields.inline_functions.contains_key("__jump_addr") {
        return Err(Error {
            span,
            msg: "If conditionals require the inline function '__jump_addr(addr)' to be declared."
                .to_string(),
        });
    }

    let mut results = eval_block(actions, ctx, None)?;

    let new_ctx = ActionContext {
        fields: ctx.fields.clone(),
        current_address: ctx.current_address + results.code_len(),
        variables: ctx.variables.clone(),
    };

    let mut jump_back = eval_action_inline(
        &("__jump_addr", span),
        span,
        &[ArgumentExpr::Num((
            NumExpr::Value(Value::memory((ctx.current_address) as i64)),
            span,
        ))],
        &[],
        &new_ctx,
    )?;

    // Body code
    // Jump back to top of body code
    results.variables.take();
    jump_back.variables.take();

    results.merge(jump_back);

    Ok(results)
}

pub fn eval_action_while<'src, 'a>(
    lhs: &'a ArgumentExpr<'src>,
    rhs: &'a ArgumentExpr<'src>,
    op: BooleanOp,
    span: Span,
    actions: &'a [Spanned<Action<'src>>],
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    // We need to swap, since we only want to jump away when we're not meeting the condition
    let op = BooleanOp::invert(&op);

    let (pair, lhs, op, rhs) = match (lhs, rhs) {
        (ArgumentExpr::Reg(_), ArgumentExpr::Reg(_)) => (ArgumentPair::RegReg, lhs, op, rhs),
        (ArgumentExpr::Reg(_), ArgumentExpr::Num(_)) => (ArgumentPair::RegImm, lhs, op, rhs),
        (ArgumentExpr::Num(_), ArgumentExpr::Reg(_)) => {
            let (n_lhs, n_op, n_rhs) = BooleanOp::swap(lhs, &op, rhs);
            (ArgumentPair::RegImm, n_lhs, n_op, n_rhs)
        }
        (ArgumentExpr::Num(_), ArgumentExpr::Num(_)) => {
            return Err(Error {
                span,
                msg: "Can't compare two immediates together in a runtime if. Try prefixing the if statement with a # if this is intended.".to_string()
            })
        }
    };

    if !ctx.fields.inline_functions.contains_key("__jump_addr") {
        return Err(Error {
            span,
            msg: "If conditionals require the inline function '__jump_addr(addr)' to be declared."
                .to_string(),
        });
    }

    let function = get_compiler_function(&pair, &op);
    if !ctx.fields.inline_functions.contains_key(function) {
        match pair {
            ArgumentPair::RegReg => {
                return Err(Error {
                    span,
                    msg: format!(
                        "This operator requires the inline function '{function}($lhs, $rhs, address)' to be declared."
                    ),
                });
            }
            ArgumentPair::RegImm => {
                return Err(Error {
                    span,
                    msg: format!(
                        "This operator requires the inline function '{function}($lhs, rhs_imm, address)' to be declared."
                    ),
                });
            }
        }
    }

    let condition_size = eval_action_inline(
        &(function, span),
        span,
        &[
            lhs.clone(),
            rhs.clone(),
            ArgumentExpr::Num((NumExpr::Value(Value::memory(0)), span)),
        ],
        &[],
        ctx,
    )?
    .code_len();

    let mut new_ctx = ActionContext {
        fields: ctx.fields.clone(),
        current_address: ctx.current_address + condition_size,
        variables: ctx.variables.clone(),
    };

    let mut results = eval_block(actions, &new_ctx, None)?;

    new_ctx.current_address = ctx.current_address + condition_size + results.code_len();

    let mut jump_back = eval_action_inline(
        &("__jump_addr", span),
        span,
        &[ArgumentExpr::Num((
            NumExpr::Value(Value::memory((ctx.current_address) as i64)),
            span,
        ))],
        &[],
        ctx,
    )?;

    let mut condition = eval_action_inline(
        &(function, span),
        span,
        &[
            lhs.clone(),
            rhs.clone(),
            ArgumentExpr::Num((
                NumExpr::Value(Value::memory(
                    (ctx.current_address
                        + condition_size
                        + results.code_len()
                        + jump_back.code_len()) as i64,
                )),
                span,
            )),
        ],
        &[],
        ctx,
    )?;

    condition.variables.take();
    results.variables.take();
    jump_back.variables.take();

    condition.merge(results);
    condition.merge(jump_back);

    Ok(condition)
}

pub fn eval_action_runtime_if<'src, 'a>(
    lhs: &'a ArgumentExpr<'src>,
    rhs: &'a ArgumentExpr<'src>,
    op: BooleanOp,
    span: Span,
    true_actions: &'a [Spanned<Action<'src>>],
    else_actions: &'a [Spanned<Action<'src>>],
    ctx: &'a ActionContext<'src>,
) -> Result<ActionResult<'src>, Error> {
    // We need to swap, since we only want to jump away when we're not meeting the condition
    let op = BooleanOp::invert(&op);

    let (pair, lhs, op, rhs) = match (lhs, rhs) {
        (ArgumentExpr::Reg(_), ArgumentExpr::Reg(_)) => (ArgumentPair::RegReg, lhs, op, rhs),
        (ArgumentExpr::Reg(_), ArgumentExpr::Num(_)) => (ArgumentPair::RegImm, lhs, op, rhs),
        (ArgumentExpr::Num(_), ArgumentExpr::Reg(_)) => {
            let (n_lhs, n_op, n_rhs) = BooleanOp::swap(lhs, &op, rhs);
            (ArgumentPair::RegImm, n_lhs, n_op, n_rhs)
        }
        (ArgumentExpr::Num(_), ArgumentExpr::Num(_)) => {
            return Err(Error {
                span,
                msg: "Can't compare two immediates together in a runtime if. Try prefixing the if statement with a # if this is intended.".to_string()
            })
        }
    };

    if !ctx.fields.inline_functions.contains_key("__jump_addr") {
        return Err(Error {
            span,
            msg: "If conditionals require the inline function '__jump_addr(addr)' to be declared."
                .to_string(),
        });
    }

    let function = get_compiler_function(&pair, &op);
    if !ctx.fields.inline_functions.contains_key(function) {
        match pair {
            ArgumentPair::RegReg => {
                return Err(Error {
                    span,
                    msg: format!(
                        "This operator requires the inline function '{function}($lhs, $rhs, address)' to be declared."
                    ),
                });
            }
            ArgumentPair::RegImm => {
                return Err(Error {
                    span,
                    msg: format!(
                        "This operator requires the inline function '{function}($lhs, rhs_imm, address)' to be declared."
                    ),
                });
            }
        }
    }

    // We now get to assemble the code.
    // The layout is as follows:
    //   <comparison code>
    //   <true code>
    //   [if else code > 0]
    //   | <jmp>
    //   | <else code>

    let mut sizing_ctx = ActionContext {
        fields: EvalFields {
            context: EvalType::Sizing,
            ..ctx.fields
        },
        current_address: 0,
        variables: ctx.variables.clone(),
    };

    let inline_res_size = eval_action_inline(
        &(function, span),
        span,
        &[
            lhs.clone(),
            rhs.clone(),
            ArgumentExpr::Num((NumExpr::Value(Value::memory(0)), span)),
        ],
        &[],
        &sizing_ctx,
    )?
    .code_len();

    let mut new_ctx = ActionContext {
        fields: ctx.fields.clone(),
        current_address: ctx.current_address + inline_res_size,
        variables: ctx.variables.clone(),
    };

    if else_actions.is_empty() {
        let mut true_result = eval_block(true_actions, &new_ctx, None)?;

        let mut inline_res = eval_action_inline(
            &(function, span),
            span,
            &[
                lhs.clone(),
                rhs.clone(),
                ArgumentExpr::Num((
                    NumExpr::Value(Value::memory(
                        (ctx.current_address + inline_res_size + true_result.code_len()) as i64,
                    )),
                    span,
                )),
            ],
            &[],
            &sizing_ctx,
        )?;

        sizing_ctx.current_address += true_result.code_len();

        // drain variables
        inline_res.variables.take();
        true_result.variables.take();

        inline_res.merge(true_result);
        Ok(inline_res)
    } else {
        // Evaluate true block
        let mut true_result = eval_block(true_actions, &new_ctx, None)?;

        // Evaluate the size of the end of true
        let return_size = eval_action_inline(
            &("__jump_addr", span),
            span,
            &[ArgumentExpr::Num((NumExpr::Value(Value::memory(0)), span))],
            &[],
            &sizing_ctx,
        )?
        .code_len();

        let after_true_address = new_ctx.current_address + true_result.code_len();
        new_ctx.current_address = after_true_address + return_size;

        // Evaluate else, now that we know where it goes
        let mut else_result = eval_block(else_actions, &new_ctx, None)?;
        new_ctx.current_address = after_true_address;

        // End of the entire statement
        let out = (after_true_address + return_size + else_result.code_len()) as i64;

        // We now know where result needs to point to
        let mut return_result = eval_action_inline(
            &("__jump_addr", span),
            span,
            &[ArgumentExpr::Num((
                NumExpr::Value(Value::memory(out)),
                span,
            ))],
            &[],
            &sizing_ctx,
        )?;

        // We now know where the branch needs to point to
        let mut inline_res = eval_action_inline(
            &(function, span),
            span,
            &[
                lhs.clone(),
                rhs.clone(),
                ArgumentExpr::Num((
                    NumExpr::Value(Value::memory(
                        (after_true_address + return_result.code_len()) as i64,
                    )),
                    span,
                )),
            ],
            &[],
            &sizing_ctx,
        )?;

        // drain variables
        inline_res.variables.take();
        true_result.variables.take();
        return_result.variables.take();
        else_result.variables.take();

        // Combine all of them
        let res = ActionResult::merge_all([inline_res, true_result, return_result, else_result]);
        Ok(res)
    }
}
