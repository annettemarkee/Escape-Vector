use core::fmt;
use std::{arch::x86_64, collections::HashMap};

use anyhow::Result;
use ariadne::{Color, Label, Report, ReportKind, Source, sources};
use chumsky::{
    extra::Err,
    input::{Emitter, ValueInput},
    prelude::*,
    text::Char,
};

use crate::instructions::{IInstruction, RInstruction};

// A few type definitions to be used by our parsers below
pub type Span = SimpleSpan;
pub type Spanned<T> = (T, Span);

#[derive(Debug)]
struct Error {
    span: Span,
    msg: String,
}

#[derive(Clone, Debug, PartialEq)]
enum InstrType {
    RType,
    IType,
}

#[derive(Clone, Debug, PartialEq)]
enum Token<'src> {
    Op(&'src str),
    Ctrl(&'src str),
    Num(i64),
    Ident(&'src str),
    Type(&'src str),
    Instr(InstrType, &'src str),
    Inline,
    Macro,
    Fn,
    Const,
    Let,
    Set,
    If,
    Else,
}

impl fmt::Display for Token<'_> {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            Token::Op(x) => write!(f, "{x}"),
            Token::Ctrl(x) => write!(f, "{x}"),
            Token::Num(x) => write!(f, "{x}"),
            Token::Ident(x) => write!(f, "{x}"),
            Token::Instr(_, x) => write!(f, "{x}"),
            Token::Type(x) => write!(f, "{x}"),
            Token::Inline => write!(f, "inline"),
            Token::Macro => write!(f, "macro"),
            Token::Fn => write!(f, "fn"),
            Token::Const => write!(f, "const"),
            Token::Let => write!(f, "let"),
            Token::Set => write!(f, "set"),
            Token::If => write!(f, "if"),
            Token::Else => write!(f, "else"),
        }
    }
}

fn num_lexer<'src>() -> impl Parser<'src, &'src str, Token<'src>, extra::Err<Rich<'src, char, Span>>>
{
    let int = |radix| {
        any()
            .filter(move |c: &char| c.is_digit(radix))
            .repeated()
            .at_least(1)
            .to_slice()
    };

    let hex_num = just("0x")
        .ignore_then(int(16))
        .map(|s| Token::Num(i64::from_str_radix(s, 16).unwrap()));

    let bin_num = just("0b")
        .ignore_then(int(2))
        .map(|s| Token::Num(i64::from_str_radix(s, 2).unwrap()));

    let oct_num = just("0o")
        .ignore_then(int(8))
        .map(|s| Token::Num(i64::from_str_radix(s, 8).unwrap()));

    let plain_num = int(10).from_str().unwrapped().map(Token::Num);

    choice((hex_num, bin_num, oct_num, plain_num))
}

fn lexer<'src>()
-> impl Parser<'src, &'src str, Vec<Spanned<Token<'src>>>, extra::Err<Rich<'src, char, Span>>> {
    let num = num_lexer();

    let op = one_of("+*-/!=<>^&|%")
        .repeated()
        .at_least(1)
        .to_slice()
        .map(Token::Op);

    let ident = text::ascii::ident().map(|ident: &str| match ident {
        "add" | "addu" | "addcu" | "sub" | "cmp" | "and" | "or" | "xor" | "not" | "lsh" | "ash"
        | "load" | "stor" => Token::Instr(InstrType::RType, ident),
        "addi" | "addui" | "addci" | "addcui" | "subi" | "cmpi" | "lshi" | "rshi" => {
            Token::Instr(InstrType::IType, ident)
        }
        "reg" | "int" => Token::Type(ident),
        "if" => Token::If,
        "else" => Token::Else,
        "macro" => Token::Macro,
        "inline" => Token::Inline,
        "fn" => Token::Fn,
        "const" => Token::Const,
        "let" => Token::Let,
        "set" => Token::Set,
        _ => Token::Ident(ident),
    });

    let ctrl =
        choice(["(", ")", "[", "]", "{", "}", ";", ",", "$", "->", "@"].map(just)).map(Token::Ctrl);

    let token = num.or(ctrl).or(op).or(ident);

    let singleline_comment = just("//")
        .then(any().and_is(just("\n").not()).repeated())
        .padded();

    let multiline_comment = just("/*")
        .then(any().and_is(just("*/").not()).repeated())
        // We have to then_ignore here because single line_comment keeps track of two values
        .then_ignore(just("*/"))
        .padded();

    let comment = choice((singleline_comment, multiline_comment))
        .padded()
        .repeated();

    token
        .map_with(|tok, e| (tok, e.span()))
        .padded_by(comment)
        .padded()
        .recover_with(skip_then_retry_until(any().ignored(), end()))
        .repeated()
        .collect()
}

#[derive(Clone, Debug, PartialEq)]
pub struct MachineCode(u16);

impl From<MachineCode> for u16 {
    fn from(value: MachineCode) -> Self {
        value.0
    }
}

#[derive(Clone, Debug, PartialEq)]
struct Top<'src> {
    functions: HashMap<&'src str, Function<'src>>,
}

#[derive(Clone, Debug, PartialEq)]
struct Function<'src> {
    args: Vec<&'src str>,
    span: Span,
    out: Vec<&'src str>,
    body: Vec<Spanned<Action<'src>>>,
}

#[derive(Clone, Debug, PartialEq)]
enum Action<'src> {
    RInstr {
        instr: &'src str,
        dest: Spanned<NumExpr>,
        src: Spanned<NumExpr>,
    },
    IInstr {
        instr: &'src str,
        dest: Spanned<NumExpr>,
        imm: Spanned<NumExpr>,
    },
}

#[derive(Clone, Debug, PartialEq)]
enum BinaryOp {
    Add,
    Sub,
    Mul,
    Div,
    Mod,
}

#[derive(Clone, Debug, PartialEq)]
enum Value {
    Num(i64),
}

#[derive(Clone, Debug, PartialEq)]
enum NumExpr {
    Error,
    Value(Value),
    Binary(Box<Spanned<Self>>, BinaryOp, Box<Spanned<Self>>),
    Neg(Box<Spanned<Self>>),
}

impl fmt::Display for Value {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            Value::Num(val) => write!(f, "{val}"),
        }
    }
}

impl Value {
    fn num(self, span: Span) -> Result<i64, Error> {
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
) -> impl Parser<'tokens, I, Spanned<NumExpr>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
where
    I: ValueInput<'tokens, Token = Token<'src>, Span = Span>,
    P: Parser<'tokens, I, Spanned<NumExpr>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone,
{
    let pos = just(Token::Op("+")).ignore_then(inner.clone());
    let neg = just(Token::Op("-"))
        .ignore_then(inner.clone())
        .map_with(|exp, e| (NumExpr::Neg(Box::new(exp)), e.span()));
    inner.or(pos).or(neg)
}

fn single_val_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Spanned<NumExpr>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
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

fn num_expr_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Spanned<NumExpr>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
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

        sum.labelled("number expression").as_context()
    })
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

fn action_parser<'tokens, 'src: 'tokens, I>()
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
}

fn top_parser<'tokens, 'src: 'tokens, I>()
-> impl Parser<'tokens, I, Top<'src>, extra::Err<Rich<'tokens, Token<'src>, Span>>> + Clone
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

    let func = just(Token::Fn)
        .ignore_then(
            ident
                .map_with(|name, e| (name, e.span()))
                .labelled("function name"),
        )
        .then(args)
        .map_with(|start, e| (start, e.span()))
        .then(action_parser().delimited_by(just(Token::Ctrl("{")), just(Token::Ctrl("}"))))
        .map(|(((name, args), span), body)| {
            (
                name,
                Function {
                    args,
                    span,
                    out: vec![],
                    body,
                },
            )
        })
        .labelled("function");

    func.repeated()
        .collect::<Vec<_>>()
        .validate(|fs, _, emitter| {
            let mut funcs = HashMap::new();
            for ((name, name_span), f) in fs {
                if funcs.insert(name, f).is_some() {
                    emitter.emit(Rich::custom(
                        name_span,
                        format!("Function {name} already exists"),
                    ));
                }
            }
            Top { functions: funcs }
        })
}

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

    use super::*;

    #[test]
    fn test_num_hex() {
        let num_parser = num_lexer();

        let input = "0x0B0A";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0xB0A));

        let input = "0x1F0A";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0x1F0A));

        let input = "0x1f0a";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0x1F0A));

        let input = "0x0000";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0x0));

        let input = "0X1";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0x1Zf";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);
    }

    #[test]
    fn test_num_bin() {
        let num_parser = num_lexer();

        let input = "0b0101";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0b101));

        let input = "0b1111";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0b1111));

        let input = "0b0000";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0b0));

        let input = "0B1";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0b2";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0b12";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);
    }

    #[test]
    fn test_num_oct() {
        let num_parser = num_lexer();

        let input = "0o0707";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0o707));

        let input = "0o1600";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0o1600));

        let input = "0o0000";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(0o0));

        let input = "0O1";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0o9";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);
    }

    #[test]
    fn test_num_dec() {
        let num_parser = num_lexer();

        let input = "";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "A";
        let output = num_parser.parse(input).into_output();
        assert_eq!(output, None);

        let input = "0990";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(990));

        let input = "1";
        let output = num_parser.parse(input).into_output().unwrap();
        assert_eq!(output, Token::Num(1));
    }

    #[test]
    fn lex_immediate() {
        let lex = lexer();

        let input = r#"
            addi 10 5
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Instr(InstrType::IType, "addi"),
            Token::Num(10),
            Token::Num(5),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_register() {
        let lex = lexer();

        let input = r#"
            add $10 5
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Instr(InstrType::RType, "add"),
            Token::Ctrl("$"),
            Token::Num(10),
            Token::Num(5),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_comment() {
        let lex = lexer();

        let input = r#"
            // This is a comment
            add $10 5
            /* This is also a comment
            addi 10 5
            */
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Instr(InstrType::RType, "add"),
            Token::Ctrl("$"),
            Token::Num(10),
            Token::Num(5),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_function() {
        let lex = lexer();

        let input = r#"
            fn test_function(var1, var2) -> out {}
        "#;

        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Fn,
            Token::Ident("test_function"),
            Token::Ctrl("("),
            Token::Ident("var1"),
            Token::Ctrl(","),
            Token::Ident("var2"),
            Token::Ctrl(")"),
            Token::Ctrl("->"),
            Token::Ident("out"),
            Token::Ctrl("{"),
            Token::Ctrl("}"),
        ];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_words() {
        let lex = lexer();

        let input = "macro";
        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![Token::Macro];

        assert_eq!(res, desired);

        let input = "inline";
        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![Token::Inline];

        assert_eq!(res, desired);
    }

    #[test]
    fn lex_expression() {
        let lex = lexer();

        let input = "(5 * 5 - 3)";
        let res: Vec<_> = lex
            .parse(input)
            .into_output()
            .unwrap()
            .iter()
            .map(|(t, _)| t.clone())
            .collect();

        let desired = vec![
            Token::Ctrl("("),
            Token::Num(5),
            Token::Op("*"),
            Token::Num(5),
            Token::Op("-"),
            Token::Num(3),
            Token::Ctrl(")"),
        ];

        assert_eq!(res, desired);
    }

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
