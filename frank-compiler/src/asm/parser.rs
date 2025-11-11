use core::fmt;
use std::collections::HashMap;

use anyhow::Result;
use chumsky::{input::ValueInput, prelude::*};
use indexmap::IndexMap;

use crate::asm::{
    Error, Span, Spanned,
    lexer::{InstrType, Token},
};

enum TopExpr<'src> {
    Func(Spanned<&'src str>, Function<'src>),
    Inline(Spanned<&'src str>, Inline<'src>),
    Store(AutomaticStore<'src>),
    Const(Spanned<&'src str>, Spanned<NumExpr<'src>>),
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Top<'src> {
    pub(super) functions: HashMap<&'src str, Function<'src>>,
    pub(super) stores: Vec<AutomaticStore<'src>>,
    pub(super) consts: IndexMap<&'src str, Spanned<NumExpr<'src>>>,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct AutomaticStore<'src> {
    pub(super) name: Spanned<&'src str>,
    pub(super) contents: Vec<Spanned<NumExpr<'src>>>,
    pub(super) span: Span,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Function<'src> {
    pub(super) args: Vec<&'src str>,
    pub(super) span: Span,
    pub(super) out: Vec<&'src str>,
    pub(super) body: Vec<Spanned<Action<'src>>>,
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Inline<'src> {
    pub(super) args: Vec<&'src str>,
    pub(super) span: Span,
    pub(super) out: Vec<&'src str>,
    pub(super) body: Vec<Spanned<Action<'src>>>,
}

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
    Let {
        variable: Spanned<&'src str>,
        expression: Spanned<NumExpr<'src>>,
    },
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum BinaryOp {
    Add,
    Sub,
    Mul,
    Div,
    Mod,
}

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
    pub fn num(self, span: Span) -> Result<i64, Error> {
        Ok(self.num)
    }

    pub fn normal(num: i64) -> Value {
        Value {
            num,
            depends: ValueDepends::Normal,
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
        + Clone,
{
    let pos = just(Token::Op("+")).ignore_then(inner.clone());
    let neg = just(Token::Op("-"))
        .ignore_then(inner.clone())
        .map_with(|exp, e| (NumExpr::Neg(Box::new(exp)), e.span()));
    inner.or(pos).or(neg)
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

    unary_wrap_parser(num.or(variable).map_with(|expr, e| (expr, e.span())))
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

        let op = just(Token::Op("*"))
            .to(BinaryOp::Mul)
            .or(just(Token::Op("/")).to(BinaryOp::Div));

        let product = unary
            .clone()
            .foldl_with(op.then(unary).repeated(), |a, (op, b), e| {
                (NumExpr::Binary(Box::new(a), op, Box::new(b)), e.span())
            });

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
    let ident = select! { Token::Ident(ident) => ident };

    let expr = single_val_parser()
        .or(num_expr_parser().delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")"))));

    let rtype = select! { Token::Instr(InstrType::RType, x) => x }
        .then_ignore(just(Token::Ctrl("$")))
        .then(expr.clone())
        .then_ignore(just(Token::Ctrl("$")))
        .then(expr.clone())
        .map(|((s, v1), v2)| Action::RInstr {
            instr: s,
            dest: v1,
            src: v2,
        });

    let itype = select! { Token::Instr(InstrType::IType, x) => x }
        .then_ignore(just(Token::Ctrl("$")))
        .then(expr.clone())
        .then(expr)
        .map(|((s, v1), v2)| Action::IInstr {
            instr: s,
            dest: v1,
            imm: v2,
        });

    let let_action = just(Token::Let)
        .ignore_then(ident)
        .map_with(|s, e| (s, e.span()))
        .then_ignore(just(Token::Op("=")))
        .then(num_expr_parser())
        .map(|(s, e)| Action::Let {
            variable: s,
            expression: e,
        });

    let action = rtype.or(itype).or(let_action);

    action
        .map_with(|expr, e| (expr, e.span()))
        .recover_with(skip_then_retry_until(
            any().ignored(),
            just(Token::Ctrl(";")).ignored(),
        ))
        .then_ignore(just(Token::Ctrl(";")))
        .repeated()
        .collect()
        .boxed()
}

fn function_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, TopExpr<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    // Token::Ident
    let ident = select! { Token::Ident(ident) => ident };

    // List of Token::Ident
    let args = ident
        .separated_by(just(Token::Ctrl(",")))
        .allow_trailing()
        .collect()
        .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")")))
        .labelled("function args");

    just(Token::Fn)
        .ignore_then(
            ident
                .map_with(|name, e| (name, e.span()))
                .labelled("function name"),
        )
        .then(args)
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

    // List of Token::Ident
    let args = ident
        .separated_by(just(Token::Ctrl(",")))
        .allow_trailing()
        .collect()
        .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")")))
        .labelled("inline args");

    just(Token::Inline)
        .ignore_then(
            ident
                .map_with(|name, e| (name, e.span()))
                .labelled("inline function name"),
        )
        .then(args)
        .map_with(|start, e| (start, e.span()))
        .then(action_parser().delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))))
        .map(|(((name, args), span), body)| {
            TopExpr::Inline(
                name,
                Inline {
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
        .labelled("memory contents");

    just(Token::Store)
        .ignore_then(ident)
        .map_with(|n, e| (n, e.span()))
        .then_ignore(just(Token::Op("=")))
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
        const_parser(),
    ))
    .repeated()
    .collect::<Vec<_>>()
    .validate(|fs, _, emitter| {
        let mut functions = HashMap::new();
        let mut automatic_stores = HashMap::new();
        let mut consts = IndexMap::new();
        let mut inline = IndexMap::new();

        let contains = |i: &IndexMap<_, _>,
                        c: &IndexMap<_, _>,
                        s: &HashMap<_, _>,
                        f: &HashMap<_, _>,
                        name,
                        span| {
            if i.contains_key(name) {
                return Some(Rich::custom(
                    span,
                    format!("Inline function with identifier '{}' already exists", name),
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
            match expr {
                TopExpr::Func(name, func) => {
                    if let Some(err) = contains(
                        &inline,
                        &consts,
                        &automatic_stores,
                        &functions,
                        name.0,
                        name.1,
                    ) {
                        emitter.emit(err);
                    } else {
                        functions.insert(name.0, func);
                    }
                }
                TopExpr::Store(s) => {
                    let name = s.name;
                    if let Some(err) = contains(
                        &inline,
                        &consts,
                        &automatic_stores,
                        &functions,
                        name.0,
                        name.1,
                    ) {
                        emitter.emit(err);
                    } else {
                        automatic_stores.insert(name.0, s);
                    }
                }
                TopExpr::Const(name, expr) => {
                    if let Some(err) = contains(
                        &inline,
                        &consts,
                        &automatic_stores,
                        &functions,
                        name.0,
                        name.1,
                    ) {
                        emitter.emit(err);
                    } else {
                        consts.insert(name.0, expr);
                    }
                }
                TopExpr::Inline(name, inline_func) => {
                    if let Some(err) = contains(
                        &inline,
                        &consts,
                        &automatic_stores,
                        &functions,
                        name.0,
                        name.1,
                    ) {
                        emitter.emit(err);
                    } else {
                        inline.insert(name.0, inline_func);
                    }
                }
            }
        }
        if !functions.contains_key("main") {
            emitter.emit(Rich::custom(
                SimpleSpan {
                    start: 0,
                    end: 1,
                    context: (),
                },
                "No function with name 'main'",
            ));
        }
        Top {
            functions,
            stores: automatic_stores.into_values().collect(),
            consts,
        }
    })
    .boxed()
}
