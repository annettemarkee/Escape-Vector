use core::fmt;
use std::collections::HashMap;

use anyhow::Result;
use chumsky::{input::ValueInput, prelude::*};
use indexmap::IndexMap;

use crate::asm::{
    Error, Span, Spanned,
    lexer::{InstrType, Token},
};

/// Top-level expression. This is the default "mode" of the parser.
enum TopExpr<'src> {
    Func(Spanned<&'src str>, Function<'src>),
    Inline(Spanned<&'src str>, Inline<'src>),
    Store(AutomaticStore<'src>),
    Image(AutomaticImage<'src>),
    Const(Spanned<&'src str>, Spanned<NumExpr<'src>>),
}

impl<'src> TopExpr<'src> {
    fn name(&self) -> &Spanned<&'src str> {
        match self {
            TopExpr::Func(name, _) => name,
            TopExpr::Inline(name, _) => name,
            TopExpr::Store(store) => &store.name,
            TopExpr::Image(image) => &image.name,
            TopExpr::Const(name, _) => name,
        }
    }
}

/// A wrapper for all things at the top
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Top<'src> {
    pub(super) functions: HashMap<&'src str, Function<'src>>,
    pub(super) stores: Vec<AutomaticStore<'src>>,
    pub(super) images: Vec<AutomaticImage<'src>>,
    pub(super) consts: IndexMap<&'src str, Spanned<NumExpr<'src>>>,
    pub(super) inline: IndexMap<&'src str, Inline<'src>>,
}

/// The `store <ident> = [<contents...>]` data
#[derive(Clone, Debug, PartialEq)]
pub(super) struct AutomaticStore<'src> {
    pub(super) name: Spanned<&'src str>,
    pub(super) contents: Vec<Spanned<NumExpr<'src>>>,
    pub(super) span: Span,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct AutomaticImage<'src> {
    pub(super) name: Spanned<&'src str>,
    pub(super) path: Spanned<&'src str>,
    pub(super) width: Spanned<NumExpr<'src>>,
    pub(super) height: Spanned<NumExpr<'src>>,
    pub(super) span: Span,
}

/// The data related to a function definition
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Function<'src> {
    pub(super) args: Vec<ArgumentExpr<'src>>,
    pub(super) span: Span,
    pub(super) out: Vec<&'src str>,
    pub(super) body: Vec<Spanned<Action<'src>>>,
}

/// The data related to an inline function definition
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Inline<'src> {
    pub(super) args: Vec<Spanned<Argument<'src>>>,
    pub(super) span: Span,
    pub(super) out: Vec<Spanned<Argument<'src>>>,
    pub(super) body: Vec<Spanned<Action<'src>>>,
}

/// A single "line" of code. These will transform to some amount of `MachineCode`.
#[derive(Clone, Debug, PartialEq)]
pub(super) enum Action<'src> {
    RInstr {
        instr: &'src str,
        dest: Spanned<NumExpr<'src>>,
        src: Spanned<NumExpr<'src>>,
    },
    IInstr {
        instr: &'src str,
        dest: Spanned<NumExpr<'src>>,
        imm: Spanned<NumExpr<'src>>,
    },
    NInstr {
        instr: &'src str,
    },
    SInstr {
        instr: &'src str,
        src: Spanned<NumExpr<'src>>,
    },
    Let {
        variable: Spanned<&'src str>,
        expression: Spanned<NumExpr<'src>>,
    },
    Inline {
        name: Spanned<&'src str>,
        args: Vec<ArgumentExpr<'src>>,
        out: Vec<ArgumentExpr<'src>>,
    },
    Function {
        name: Spanned<&'src str>,
        args: Vec<ArgumentExpr<'src>>,
    },
    RuntimeIf {
        lhs: ArgumentExpr<'src>,
        rhs: ArgumentExpr<'src>,
        op: BooleanOp,
        true_body: Vec<Spanned<Action<'src>>>,
        else_body: Vec<Spanned<Action<'src>>>,
    },
    CompileIf {
        lhs: Spanned<NumExpr<'src>>,
        rhs: Spanned<NumExpr<'src>>,
        op: BooleanOp,
        true_body: Vec<Spanned<Action<'src>>>,
        else_body: Vec<Spanned<Action<'src>>>,
    },
    While {
        lhs: ArgumentExpr<'src>,
        rhs: ArgumentExpr<'src>,
        op: BooleanOp,
        actions: Vec<Spanned<Action<'src>>>,
    },
    Loop {
        actions: Vec<Spanned<Action<'src>>>,
        span: Span,
    },
    Error,
}

/// An argument to a function (contains a name)
#[derive(Clone, Debug, PartialEq)]
pub(super) enum Argument<'src> {
    Reg(&'src str),
    Num(&'src str),
}

impl<'src> Argument<'src> {
    pub fn name(&self) -> &'src str {
        match self {
            Argument::Reg(name) => name,
            Argument::Num(name) => name,
        }
    }
}

/// An argument that resolves into just a number
#[derive(Clone, Debug, PartialEq)]
pub(super) enum ArgumentExpr<'src> {
    Reg(Spanned<NumExpr<'src>>),
    Num(Spanned<NumExpr<'src>>),
}

impl<'src> ArgumentExpr<'src> {
    pub fn span(&self) -> Span {
        match self {
            ArgumentExpr::Reg(e) => e.1,
            ArgumentExpr::Num(e) => e.1,
        }
    }

    pub fn expr(&self) -> &Spanned<NumExpr<'_>> {
        match self {
            ArgumentExpr::Reg(e) => e,
            ArgumentExpr::Num(e) => e,
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum BinaryOp {
    Add,
    Sub,
    Mul,
    Div,
    Mod,
    Rsh,
    Lsh,
    And,
    Or,
    Pow,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum BooleanOp {
    Equals,
    NotEquals,
    LessThan,
    GreaterThan,
    LessThanEquals,
    GreaterThanEquals,
    Above,
    AboveEquals,
    Below,
    BelowEquals,
}

impl BooleanOp {
    pub fn swap<'src, 'a>(
        lhs: &'a ArgumentExpr<'src>,
        op: &BooleanOp,
        rhs: &'a ArgumentExpr<'src>,
    ) -> (&'a ArgumentExpr<'src>, BooleanOp, &'a ArgumentExpr<'src>) {
        match op {
            BooleanOp::Equals => (rhs, BooleanOp::Equals, lhs),
            BooleanOp::NotEquals => (rhs, BooleanOp::NotEquals, lhs),
            BooleanOp::LessThan => (rhs, BooleanOp::GreaterThan, lhs),
            BooleanOp::GreaterThan => (rhs, BooleanOp::LessThan, lhs),
            BooleanOp::LessThanEquals => (rhs, BooleanOp::GreaterThanEquals, lhs),
            BooleanOp::GreaterThanEquals => (rhs, BooleanOp::LessThanEquals, lhs),
            BooleanOp::Above => (rhs, BooleanOp::Below, lhs),
            BooleanOp::Below => (rhs, BooleanOp::Above, lhs),
            BooleanOp::AboveEquals => (rhs, BooleanOp::BelowEquals, lhs),
            BooleanOp::BelowEquals => (rhs, BooleanOp::AboveEquals, lhs),
        }
    }

    pub fn invert(op: &BooleanOp) -> BooleanOp {
        match op {
            BooleanOp::Equals => BooleanOp::NotEquals,
            BooleanOp::NotEquals => BooleanOp::Equals,
            BooleanOp::LessThan => BooleanOp::GreaterThanEquals,
            BooleanOp::GreaterThanEquals => BooleanOp::LessThan,
            BooleanOp::GreaterThan => BooleanOp::LessThanEquals,
            BooleanOp::LessThanEquals => BooleanOp::GreaterThan,
            BooleanOp::Below => BooleanOp::AboveEquals,
            BooleanOp::Above => BooleanOp::BelowEquals,
            BooleanOp::BelowEquals => BooleanOp::Above,
            BooleanOp::AboveEquals => BooleanOp::Below,
        }
    }

    pub fn eval(&self, lhs: i64, rhs: i64) -> bool {
        match self {
            BooleanOp::Equals => lhs == rhs,
            BooleanOp::NotEquals => lhs != rhs,
            BooleanOp::LessThan => lhs < rhs,
            BooleanOp::GreaterThan => lhs > rhs,
            BooleanOp::LessThanEquals => lhs <= rhs,
            BooleanOp::GreaterThanEquals => lhs >= rhs,
            BooleanOp::Above => (lhs as u64) < (rhs as u64),
            BooleanOp::Below => (lhs as u64) > (rhs as u64),
            BooleanOp::AboveEquals => (lhs as u64) <= (rhs as u64),
            BooleanOp::BelowEquals => (lhs as u64) >= (rhs as u64),
        }
    }
}

/// A classifier for a value. This will propagate through equations to keep track of if the value depends
/// on things that will need to be placed/sized.
#[derive(Clone, Debug, PartialEq)]
pub(super) enum ValueDepends {
    Normal,
    Memory,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Value {
    pub(super) num: i64,
    pub(super) depends: ValueDepends,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum NumExpr<'src> {
    Error,
    Value(Value),
    Variable(&'src str),
    Binary(Box<Spanned<Self>>, BinaryOp, Box<Spanned<Self>>),
    Neg(Box<Spanned<Self>>),
}

impl fmt::Display for Value {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        write!(f, "{}", self.num)
    }
}

impl Value {
    pub fn num(self, _span: Span) -> Result<i64, Error> {
        Ok(self.num)
    }

    pub fn normal(num: i64) -> Value {
        Value {
            num,
            depends: ValueDepends::Normal,
        }
    }

    pub fn memory(num: i64) -> Value {
        Value {
            num,
            depends: ValueDepends::Memory,
        }
    }

    pub fn precedence(depends1: &ValueDepends, depends2: &ValueDepends) -> ValueDepends {
        if *depends1 == ValueDepends::Memory || *depends2 == ValueDepends::Memory {
            ValueDepends::Memory
        } else {
            ValueDepends::Normal
        }
    }
}

fn unary_wrap_parser<'tokens, 'src: 'tokens, I, P>(
    inner: P,
) -> impl Parser<'tokens, I, Spanned<NumExpr<'src>>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
    P: Parser<'tokens, I, Spanned<NumExpr<'src>>, extra::Err<Rich<'tokens, Token<'src>, Span>>>
        + Clone
        + 'tokens,
{
    let pos = just(Token::Op("+")).ignore_then(inner.clone());
    let neg = just(Token::Op("-"))
        .ignore_then(inner.clone())
        .map_with(|exp, e| (NumExpr::Neg(Box::new(exp)), e.span()));

    choice((inner, pos, neg)).boxed()
}

fn single_val_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Spanned<NumExpr<'src>>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    let num = select! {
        Token::Num(x) => NumExpr::Value(Value::normal(x))
    }
    .labelled("value");

    let variable = select! {
        Token::Ident(ident) => NumExpr::Variable(ident)
    }
    .labelled("variable");

    unary_wrap_parser(num.or(variable).map_with(|expr, e| (expr, e.span()))).boxed()
}

pub(super) fn num_expr_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Spanned<NumExpr<'src>>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    recursive(|expr| {
        let val = single_val_parser();

        let atom = val
            .or(expr
                .clone()
                .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")"))))
            .recover_with(via_parser(nested_delimiters(
                Token::Ctrl("("),
                Token::Ctrl(")"),
                [],
                |span| (NumExpr::Error, span),
            )));

        let unary = unary_wrap_parser(atom.clone());

        let op = choice((
            just(Token::Op("<<")).to(BinaryOp::Lsh),
            just(Token::Op(">>")).to(BinaryOp::Rsh),
            just(Token::Op("&")).to(BinaryOp::And),
            just(Token::Op("|")).to(BinaryOp::Or),
            just(Token::Op("^")).to(BinaryOp::Pow),
        ));

        let shift = unary
            .clone()
            .foldl_with(op.then(unary).repeated(), |a, (op, b), e| {
                (NumExpr::Binary(Box::new(a), op, Box::new(b)), e.span())
            })
            .boxed();

        let op = choice((
            just(Token::Op("*")).to(BinaryOp::Mul),
            just(Token::Op("/")).to(BinaryOp::Div),
            just(Token::Op("%")).to(BinaryOp::Mod),
        ));

        let product = shift
            .clone()
            .foldl_with(op.then(shift).repeated(), |a, (op, b), e| {
                (NumExpr::Binary(Box::new(a), op, Box::new(b)), e.span())
            })
            .boxed();

        let op = just(Token::Op("+"))
            .to(BinaryOp::Add)
            .or(just(Token::Op("-")).to(BinaryOp::Sub));

        let sum = product
            .clone()
            .foldl_with(op.then(product).repeated(), |a, (op, b), e| {
                (NumExpr::Binary(Box::new(a), op, Box::new(b)), e.span())
            });

        sum.labelled("number expression").as_context().boxed()
    })
}

pub(super) fn action_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Vec<Spanned<Action<'src>>>, extra::Err<Rich<'tokens, Token<'src>, Span>>>
+ Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    recursive(|action_p| {
        let ident = select! { Token::Ident(ident) => ident };

        let num_expr = num_expr_parser();

        let expr = single_val_parser().or(num_expr
            .clone()
            .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")"))));

        let rtype = select! { Token::Instr(InstrType::R, x) => x }
            .then_ignore(just(Token::Ctrl("$")))
            .then(expr.clone())
            .then_ignore(just(Token::Ctrl("$")))
            .then(expr.clone())
            .map(|((s, v1), v2)| Action::RInstr {
                instr: s,
                dest: v1,
                src: v2,
            })
            .boxed();

        let itype = select! { Token::Instr(InstrType::I, x) => x }
            .then_ignore(just(Token::Ctrl("$")))
            .then(expr.clone())
            .then(expr.clone())
            .map(|((s, v1), v2)| Action::IInstr {
                instr: s,
                dest: v1,
                imm: v2,
            })
            .boxed();

        let stype = select! { Token::Instr(InstrType::S, x) => x }
            .then_ignore(just(Token::Ctrl("$")))
            .then(expr.clone())
            .map(|(s, v1)| Action::SInstr { instr: s, src: v1 });

        let ntype = select! { Token::Instr(InstrType::N, x) => Action::NInstr{ instr: x } };

        let let_action = just(Token::Let)
            .ignore_then(ident)
            .map_with(|s, e| (s, e.span()))
            .then_ignore(just(Token::Op("=")))
            .then(num_expr.clone())
            .map(|(s, e)| Action::Let {
                variable: s,
                expression: e,
            })
            .boxed();

        let arg = just(Token::Ctrl("$"))
            .or_not()
            .then(num_expr.clone())
            .map(|(r, n)| {
                if r.is_some() {
                    ArgumentExpr::Reg(n)
                } else {
                    ArgumentExpr::Num(n)
                }
            })
            .boxed();

        let args = arg
            .clone()
            .separated_by(just(Token::Ctrl(",")))
            .allow_trailing()
            .collect()
            .boxed();

        let single_arg = arg.clone().map(|i| vec![i]);

        let inline_function = just(Token::Set)
            .ignore_then(
                args.clone()
                    .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")")))
                    .or(single_arg),
            )
            .then_ignore(just(Token::Op("=")))
            .or_not()
            .then(
                just(Token::Ctrl("#"))
                    .ignore_then(ident)
                    .map_with(|n, e| (n, e.span()))
                    .then(
                        args.clone()
                            .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")"))),
                    ),
            )
            .map(|(outs, (name, args))| Action::Inline {
                name,
                args,
                out: outs.unwrap_or(Vec::new()),
            })
            .boxed();

        let normal_function = just(Token::Ctrl("@"))
            .ignore_then(ident)
            .map_with(|n, e| (n, e.span()))
            .then(args.delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")"))))
            .map(|(name, args)| Action::Function { name, args })
            .boxed();

        let bool_op = choice((
            just(Token::Op("==")).to(BooleanOp::Equals),
            just(Token::Op("!=")).to(BooleanOp::NotEquals),
            just(Token::Op("<")).to(BooleanOp::LessThan),
            just(Token::Op(">")).to(BooleanOp::GreaterThan),
            just(Token::Op("<=")).to(BooleanOp::LessThanEquals),
            just(Token::Op(">=")).to(BooleanOp::GreaterThanEquals),
            just(Token::Op("|<")).to(BooleanOp::Below),
            just(Token::Op("|>")).to(BooleanOp::Above),
            just(Token::Op("|<=")).to(BooleanOp::BelowEquals),
            just(Token::Op("|>=")).to(BooleanOp::AboveEquals),
        ))
        .boxed();

        let if_statement = just(Token::If)
            .ignore_then(arg.clone())
            .then(bool_op.clone())
            .then(arg.clone())
            .then(
                action_p
                    .clone()
                    .delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))),
            )
            .then(
                just(Token::Else)
                    .ignore_then(
                        action_p
                            .clone()
                            .delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))),
                    )
                    .or_not(),
            )
            .map(
                |((((lhs, op), rhs), actions), else_actions)| Action::RuntimeIf {
                    lhs,
                    op,
                    rhs,
                    true_body: actions,
                    else_body: else_actions.unwrap_or_default(),
                },
            )
            .boxed();

        let compile_if_statement = just(Token::Ctrl("#"))
            .ignore_then(just(Token::If))
            .ignore_then(expr.clone())
            .then(bool_op.clone())
            .then(expr.clone())
            .then(
                action_p
                    .clone()
                    .delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))),
            )
            .then(
                just(Token::Else)
                    .ignore_then(
                        action_p
                            .clone()
                            .delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))),
                    )
                    .or_not(),
            )
            .map(
                |((((lhs, op), rhs), actions), else_actions)| Action::CompileIf {
                    lhs,
                    op,
                    rhs,
                    true_body: actions,
                    else_body: else_actions.unwrap_or_default(),
                },
            )
            .boxed();

        let while_statement = just(Token::While)
            .ignore_then(arg.clone())
            .then(bool_op)
            .then(arg)
            .then(
                action_p
                    .clone()
                    .delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))),
            )
            .map(|(((lhs, op), rhs), actions)| Action::While {
                lhs,
                op,
                rhs,
                actions,
            })
            .boxed();

        let loop_statement = just(Token::Loop)
            .map_with(|_, e| e.span())
            .then(
                action_p
                    .clone()
                    .delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))),
            )
            .map(|(span, actions)| Action::Loop { actions, span })
            .boxed();

        let action = choice((
            rtype,
            itype,
            ntype,
            stype,
            let_action,
            inline_function,
            normal_function,
            if_statement,
            compile_if_statement,
            while_statement,
            loop_statement,
        ))
        .boxed();

        action
            .map_with(|expr, e| (expr, e.span()))
            .then_ignore(just(Token::Ctrl(";")))
            .repeated()
            .collect()
            .boxed()
    })
}

fn function_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, TopExpr<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    // Token::Ident
    let ident = select! { Token::Ident(ident) => ident };

    let arg = just(Token::Ctrl("$"))
        .or_not()
        .then(num_expr_parser())
        .map(|(r, n)| {
            if r.is_some() {
                ArgumentExpr::Reg(n)
            } else {
                ArgumentExpr::Num(n)
            }
        })
        .boxed();

    // List of Token::Ident
    let args = arg
        .separated_by(just(Token::Ctrl(",")))
        .allow_trailing()
        .collect()
        .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")")))
        .labelled("function args")
        .boxed();

    just(Token::Fn)
        .ignore_then(
            ident
                .map_with(|name, e| (name, e.span()))
                .labelled("function name"),
        )
        .then(args)
        .boxed()
        .map_with(|start, e| (start, e.span()))
        .then(action_parser().delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))))
        .map(|(((name, args), span), body)| {
            TopExpr::Func(
                name,
                Function {
                    args,
                    span,
                    out: vec![],
                    body,
                },
            )
        })
        .labelled("function")
        .boxed()
}

fn inline_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, TopExpr<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    // Token::Ident
    let ident = select! { Token::Ident(ident) => ident };

    let arg = ident
        .map_with(|i, e| (Argument::Num(i), e.span()))
        .or(just(Token::Ctrl("$"))
            .ignore_then(ident)
            .map_with(|i, e| (Argument::Reg(i), e.span())))
        .boxed();

    // List of Token::Ident
    let args = arg
        .clone()
        .separated_by(just(Token::Ctrl(",")))
        .allow_trailing()
        .collect()
        .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")")))
        .labelled("inline args")
        .boxed();

    let single_out = arg.map(|i| vec![i]);

    let out = just(Token::Ctrl("->"))
        .ignore_then(single_out.or(args.clone()).labelled("output variables"));

    just(Token::Inline)
        .ignore_then(
            ident
                .map_with(|name, e| (name, e.span()))
                .labelled("inline function name"),
        )
        .then(args)
        .then(out.or_not())
        .boxed()
        .map_with(|start, e| (start, e.span()))
        .then(action_parser().delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))))
        .map(|((((name, args), out), span), body)| {
            TopExpr::Inline(
                name,
                Inline {
                    args,
                    span,
                    out: out.unwrap_or(Vec::new()),
                    body,
                },
            )
        })
        .labelled("function")
        .boxed()
}

fn automatic_image_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, TopExpr<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    let ident = select! { Token::Ident(ident) => ident };

    let str_token = select! { Token::Str(string) => string };

    let num = num_expr_parser();

    just(Token::Image)
        .ignore_then(ident)
        .map_with(|n, e| (n, e.span()))
        .then_ignore(just(Token::Op("=")))
        .then(
            num.clone()
                .then_ignore(just(Token::Ctrl(",")))
                .then(num.clone())
                .then_ignore(just(Token::Ctrl(",")))
                .boxed()
                .then(str_token.map_with(|s, e| (s, e.span())))
                .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")"))),
        )
        .map_with(|start, e| (start, e.span()))
        .map(|((name, ((width, height), path)), span)| {
            TopExpr::Image(AutomaticImage {
                name,
                width,
                height,
                path,
                span,
            })
        })
        .then_ignore(just(Token::Ctrl(";")))
        .labelled("image store")
        .boxed()
}

fn automatic_store_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, TopExpr<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    let ident = select! { Token::Ident(ident) => ident };

    let num = num_expr_parser();

    let list = num
        .separated_by(just(Token::Ctrl(",")))
        .allow_trailing()
        .collect()
        .delimited_by(just(Token::Ctrl("[")), just(Token::Ctrl("]")))
        .labelled("list of memory contents")
        .boxed();

    just(Token::Store)
        .ignore_then(ident)
        .map_with(|n, e| (n, e.span()))
        .then_ignore(just(Token::Op("=")))
        .boxed()
        .then(list)
        .map_with(|start, e| (start, e.span()))
        .map(|((name, contents), span)| {
            TopExpr::Store(AutomaticStore {
                name,
                contents,
                span,
            })
        })
        .then_ignore(just(Token::Ctrl(";")))
        .labelled("memory store")
        .boxed()
}

fn const_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, TopExpr<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    let ident = select! { Token::Ident(ident) => ident };

    let num = num_expr_parser();

    just(Token::Const)
        .ignore_then(ident)
        .map_with(|n, e| (n, e.span()))
        .then_ignore(just(Token::Op("=")))
        .then(num)
        .boxed()
        .map(|(name, contents)| TopExpr::Const(name, contents))
        .then_ignore(just(Token::Ctrl(";")))
        .labelled("memory store")
        .boxed()
}

pub(super) fn top_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Top<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    choice((
        function_parser(),
        inline_parser(),
        automatic_store_parser(),
        automatic_image_parser(),
        const_parser(),
    ))
    .repeated()
    .collect::<Vec<_>>()
    .validate(|fs, _, emitter| {
        let mut functions = HashMap::new();
        let mut automatic_stores = HashMap::new();
        let mut automatic_images = HashMap::new();
        let mut consts = IndexMap::new();
        let mut inline = IndexMap::new();

        let contains = |i: &IndexMap<_, _>,
                        c: &IndexMap<_, _>,
                        s: &HashMap<_, _>,
                        f: &HashMap<_, _>,
                        p: &HashMap<_, _>,
                        name,
                        span| {
            if i.contains_key(name) {
                return Some(Rich::custom(
                    span,
                    format!("Inline function with identifier '{}' already exists", name),
                ));
            }
            if p.contains_key(name) {
                return Some(Rich::custom(
                    span,
                    format!("Image with identifier '{}' already exists", name),
                ));
            }
            if c.contains_key(name) {
                return Some(Rich::custom(
                    span,
                    format!("Constant with identifier '{}' already exists", name),
                ));
            }
            if s.contains_key(name) {
                return Some(Rich::custom(
                    span,
                    format!("Store with identifier '{}' already exists", name),
                ));
            }
            if f.contains_key(name) {
                return Some(Rich::custom(
                    span,
                    format!("Function with identifier '{}' already exists", name),
                ));
            }
            None
        };

        for expr in fs {
            let name = expr.name();

            // Check if the value already exists
            if let Some(err) = contains(
                &inline,
                &consts,
                &automatic_stores,
                &functions,
                &automatic_images,
                name.0,
                name.1,
            ) {
                emitter.emit(err);
            }
            match expr {
                TopExpr::Func(name, func) => {
                    functions.insert(name.0, func);
                }
                TopExpr::Store(s) => {
                    let name = s.name;
                    automatic_stores.insert(name.0, s);
                }
                TopExpr::Const(name, expr) => {
                    consts.insert(name.0, expr);
                }
                TopExpr::Inline(name, inline_func) => {
                    inline.insert(name.0, inline_func);
                }
                TopExpr::Image(image) => {
                    automatic_images.insert(image.name.0, image);
                }
            }
        }
        Top {
            functions,
            stores: automatic_stores.into_values().collect(),
            images: automatic_images.into_values().collect(),
            consts,
            inline,
        }
    })
    .boxed()
}
