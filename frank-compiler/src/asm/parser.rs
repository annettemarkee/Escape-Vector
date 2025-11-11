use core::fmt;
use std::collections::HashMap;

use anyhow::Result;
use chumsky::{input::ValueInput, prelude::*};

use crate::asm::{
    Error, Span, Spanned,
    lexer::{InstrType, Token},
};

enum TopExpr<'src> {
    Func(Spanned<&'src str>, Function<'src>),
    Store(AutomaticStore<'src>),
}

#[derive(Clone, Debug, PartialEq)]
pub(super) struct Top<'src> {
    pub(super) functions: HashMap<&'src str, Function<'src>>,
    pub(super) stores: Vec<AutomaticStore<'src>>,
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
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum BinaryOp {
    Add,
    Sub,
    Mul,
    Div,
    Mod,
}

impl<'src> Action<'src> {
    pub fn get_identifiers(&self) -> (Vec<Spanned<&'src str>>, Vec<&'src str>) {
        let defined = Vec::new();
        let mut identifiers = Vec::new();
        match self {
            Action::RInstr { dest, src, .. } => {
                dest.0.push_identifiers(&mut identifiers);
                src.0.push_identifiers(&mut identifiers);
            }
            Action::IInstr { dest, imm, .. } => {
                dest.0.push_identifiers(&mut identifiers);
                imm.0.push_identifiers(&mut identifiers);
            }
        }
        (defined, identifiers)
    }
}

impl<'src> NumExpr<'src> {
    pub fn push_identifiers(&self, builder: &mut Vec<&'src str>) {
        match self {
            NumExpr::Value(v) => {
                if let Value::Variable(var) = v {
                    builder.push(var);
                }
            }
            NumExpr::Binary(one, _, two) => {
                one.0.push_identifiers(builder);
                two.0.push_identifiers(builder);
            }
            NumExpr::Neg(one) => {
                one.0.push_identifiers(builder);
            }
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum Value<'src> {
    Num(i64),
    Variable(&'src str),
}

#[derive(Clone, Debug, PartialEq)]
pub(super) enum NumExpr<'src> {
    Value(Value<'src>),
    Binary(Box<Spanned<Self>>, BinaryOp, Box<Spanned<Self>>),
    Neg(Box<Spanned<Self>>),
}

impl fmt::Display for Value<'_> {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            Value::Num(val) => write!(f, "{val}"),
            Value::Variable(val) => write!(f, "{val}"),
        }
    }
}

impl Value<'_> {
    pub fn num(self, span: Span) -> Result<i64, Error> {
        if let Value::Num(x) = self {
            Ok(x)
        } else {
            Err(Error {
                span,
                msg: format!("'{self}' is not a number"),
            })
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
        Token::Num(x) => NumExpr::Value(Value::Num(x))
    }
    .labelled("value")
    .map_with(|expr, e| (expr, e.span()));

    unary_wrap_parser(num)
}

pub(super) fn num_expr_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Spanned<NumExpr<'src>>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    recursive(|expr| {
        let val = single_val_parser();
        let atom = val.or(expr
            .clone()
            .delimited_by(just(Token::Ctrl("(")), just(Token::Ctrl(")"))));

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

    let atom = rtype.or(itype);

    atom.map_with(|expr, e| (expr, e.span()))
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

pub(super) fn top_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Top<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
{
    choice((function_parser(), automatic_store_parser()))
        .repeated()
        .collect::<Vec<_>>()
        .validate(|fs, _, emitter| {
            let mut functions = HashMap::new();
            let mut automatic_stores = HashMap::new();

            for expr in fs {
                match expr {
                    TopExpr::Func(name, func) => {
                        if functions.insert(name.0, func).is_some() {
                            emitter.emit(Rich::custom(
                                name.1,
                                format!("Function '{}' already exists", name.0),
                            ));
                        }
                    }
                    TopExpr::Store(s) => {
                        let name = s.name;
                        if automatic_stores.insert(s.name.0, s).is_some() {
                            emitter.emit(Rich::custom(
                                name.1,
                                format!("Store with identifier '{}' already exists", name.0),
                            ));
                        }
                    }
                }
            }
            Top {
                functions,
                stores: automatic_stores.into_values().collect(),
            }
        })
        .boxed()
}
